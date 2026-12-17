# =============================================================================
# HECTOR Runner for the KeyExpand Module
# =============================================================================

set SPC_DIR  $::env(SPC_DIR)
set SPC_SRCS $::env(SPC_SRCS)
set DPV_SRCS $::env(DPV_SRCS)
set HDL_SRCS $::env(HDL_SRCS)
set AES_MODE $::env(AES_MODE)

set OUT_DIR "build/vcf/decrypt"
file mkdir $OUT_DIR

# Map AES_MODE to the particular width cycle parameters
if {$AES_MODE eq "128"} {
	set NUM_ROUNDS 10
    set LAST_CYCLE 11
    set KEYEXP_TOP "KeyExpand128"
} elseif {$AES_MODE eq "192"} {
	set NUM_ROUNDS 12
    set LAST_CYCLE 13
    set KEYEXP_TOP "KeyExpand192"
} elseif {$AES_MODE eq "256"} {
	set NUM_ROUNDS 14
    set LAST_CYCLE 15
    set KEYEXP_TOP "KeyExpand256"
} else {
	error "Unsupported AES_MODE=$AES_MODE (use 128, 192, or 256)"
}

# HECTOR uses number of edges and not cycles.
proc cyc_in  {n} { expr {2 * $n - 1} }; # Odd phase: drive inputs
proc cyc_out {n} { expr {2 * $n} };     # Even phase: observe outputs

proc compile_spec {} {
	create_design -name spec -top keyexp_hector_wrapper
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

    # Assumption - A handshake occurs on the keytext interface on some cycele c0
    # - Assume the DUT starts in S0 with Rcon == 8'h01 so that kt_rdy is high
    assume spec.K(1) == impl.kt([cyc_in  1])
    assume spec.K(1) == impl.kt([cyc_out 1])
    assume impl.kt_vld([cyc_in  1])
    assume impl.kt_vld([cyc_out 1])
    assume impl.keyexp_state([cyc_in  1]) == 0

    # Lemma - Ciphertext handshake sanity check
    # - This is tested by pt_valid and other FPVs
    lemma ct_hs = (impl.ct_vld([cyc_in 1]) && impl.ct_rdy([cyc_in 1]))

    # Lemma - Next roundkey DUT sanity check
    # - DUT must request the next roundkey on every cycle of the decryption.
    set checks {}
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
