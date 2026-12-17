# =============================================================================
# HECTOR Runner for the Decrypt Module
# =============================================================================

set SPC_DIR  $::env(SPC_DIR)
set SPC_SRCS $::env(SPC_SRCS)
set DPV_SRCS $::env(DPV_SRCS)
set HDL_SRCS $::env(HDL_SRCS)
set AES_MODE $::env(AES_MODE)

set DECRYPT_TOP "decrypt"
set OUT_DIR "build/vcf/decrypt"
file mkdir $OUT_DIR

# Map AES_MODE to the particular width cycle parameters
if {$AES_MODE eq "128"} {
	set NUM_ROUNDS 10
    set PT_CYCLE 11
    set KLEN_SEL 2'b00
} elseif {$AES_MODE eq "192"} {
	set NUM_ROUNDS 12
    set PT_CYCLE 13
    set KLEN_SEL 2'b01
} elseif {$AES_MODE eq "256"} {
	set NUM_ROUNDS 14
    set PT_CYCLE 15
    set KLEN_SEL 2'b10
} else {
	error "Unsupported AES_MODE=$AES_MODE (use 128, 192, or 256)"
}

# HECTOR uses number of edges and not cycles.
proc cyc_in  {n} { expr {2 * $n - 1} }; # Odd phase: drive inputs
proc cyc_out {n} { expr {2 * $n} };     # Even phase: observe outputs

proc compile_spec {} {
	create_design -name spec -top decrypt_hector_wrapper
	cppan -m64 -I$::SPC_DIR -DAES_MODE=$::AES_MODE {*}$::SPC_SRCS {*}$::DPV_SRCS
	compile_design spec
}

proc compile_impl {} {
	create_design -name impl -top $::DECRYPT_TOP -clock clk
	vcs -sverilog -timescale=1ns/10ps {*}$::HDL_SRCS
    set_cutpoint State
	compile_design impl
}

# Fully generic datapath verification:
# - Minimal constraints on initial DUT state (allow history to vary arbitrarily)
# - Minimal constraints on DUT inputs (allow future to vary arbitrarily)
# - Prove that output matches and DUT returns io initial state
# - Proof for one transaction is a proof for all transaction sequences by induction
proc ual {} {
    # Assumption - Reset is not asserted
    for {set c 1} {$c <= $::PT_CYCLE} {incr c} {
        assume impl.rst([cyc_in  $c]) == 0
        assume impl.rst([cyc_out $c]) == 0
    }

    # Assumption - klen_sel is consistent with AES_MODE (compile time parameterization)
    for {set c 1} {$c <= $::PT_CYCLE} {incr c} {
        assume impl.klen_sel([cyc_in  $c]) == $::KLEN_SEL
        assume impl.klen_sel([cyc_out $c]) == $::KLEN_SEL
    }

    # REWORK ASSUMPTION WORDING
    # Assumption - A handshake occurs on the ciphertext interface on some cycele c0
    # - Assume the DUT starts in S0 with a full key schdeulde buffer so ct_rdy is high
    assume spec.C(1) == impl.ct([cyc_in  1])
    assume spec.C(1) == impl.ct([cyc_out 1])
    assume impl.ct_vld([cyc_in  1])
    assume impl.ct_vld([cyc_out 1])
    assume impl.decrypt_state([cyc_in  1]) == 15'b1

    # Assumption - Round keys are presented to the decryption module from c0 to LATENCY
    # - KschBuffer must hold the correct key schedule at the time of decryption
    # - Decrypt must request the correct round keys from the buffer
    for {set c 1} {$c <= $::NUM_ROUNDS+1} {incr c} {
        set rk_idx [expr {$::NUM_ROUNDS+1 - $c}]
        set lsb    [expr {$rk_idx * 128}]
        set msb    [expr {$lsb + 127}]

        assume spec.RK_${rk_idx}(1) == impl.rkey([cyc_in  $c])
        assume spec.RK_${rk_idx}(1) == impl.rkey([cyc_out $c])
        assume impl.rkey_vld([cyc_in  $c])
        assume impl.rkey_vld([cyc_out $c])
    }

    # Cutpionts - Cut on all internal round states for efficiency
    # - All round states are reachable, so there is no possibility of a false counterexample
    for {set s 0} {$s < $::NUM_ROUNDS} {incr s} {
        set c [expr {$s + 2}]
        
        # Define the implementation and specification cutpoints
        cutpoint cp_spec_${s} = spec.CP_STATE_${s}(1)
        cutpoint cp_impl_${s} = impl.State([cyc_in $c])

        # Prove that the cutpoints are equal before the cut
        lemma  eq_state_${s} = (spec.CP_STATE_${s}(1) == impl.State([cyc_in $c]))

        # Assume that the cutpoints are equal after the cut
        assume cp_spec_${s} == cp_impl_${s}
    }

    # Lemma - Ciphertext handshake sanity check
    # - This is tested by pt_valid and other FPVs
    lemma ct_hs = (impl.ct_vld([cyc_in 1]) && impl.ct_rdy([cyc_in 1]))

    # Lemma - Next roundkey DUT sanity check
    # - DUT must request the next roundkey on every cycle of the decryption.
    for {set c 1} {$c <= $::NUM_ROUNDS+1} {incr c} {
        lemma next_rkey_${c} = impl.next_rkey([cyc_in $c])
    }

    # Lemma - Decrypt must return to idle after the transaction is done
    # - This is what allows for the induction proof for all transaction sequences
    lemma return_to_idle = (impl.decrypt_state([cyc_out $::PT_CYCLE]) == 15'b1)

    # Lemma - Plaintext output matches the specification
    lemma pt_valid = (impl.pt_vld([cyc_out $::PT_CYCLE]) == 1)
    lemma pt_eq    = (spec.P(1) == impl.pt([cyc_out $::PT_CYCLE]))
}

set_user_assumes_lemmas_procedure "ual"

compile_spec
compile_impl
compose

solveNB p1
proofwait

redirect -tee -file "proof_decrypt${AES_MODE}.txt" { listproof }
foreach l [concat ct_hs next_rkey return_to_idle pt_eq] {
	simcex $l -vcd "cex_decrypt${AES_MODE}_${l}.vcd"
}
