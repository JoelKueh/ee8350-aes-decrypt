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
	create_design -name impl -top $::KEYEXP_TOP -clock clk
	vcs -sverilog -timescale=1ns/10ps {*}$::HDL_SRCS
	compile_design impl
}

# Fully generic datapath verification:
# - Minimal constraints on initial DUT state (allow history to vary arbitrarily)
# - Minimal constraints on DUT inputs (allow future to vary arbitrarily)
# - Prove that output matches and DUT returns io initial state
# - Proof for one transaction is a proof for all transaction sequences by induction
proc ual {} {
    # DPV_AK1 - Keytext is presented on the ct interface on some cycle c0
    assume spec.K(1) == impl.kt([cyc_in  1])
    assume spec.K(1) == impl.kt([cyc_out 1])
    assume impl.kt_vld([cyc_in  1])
    assume impl.kt_vld([cyc_out 1])

    # DPV_AK2 - `rst` is not asserted for the entire 11-cycle key expansion
    for {set c 1} {$c <= $::LAST_CYCLE} {incr c} {
        assume impl.rst([cyc_in  $c]) == 0
        assume impl.rst([cyc_out $c]) == 0
    }

    # DPV_AK3 - `keyexp_state` is S0 when not processing keytext
    assume impl.keyexp_state([cyc_in 1]) == 0

    # DPV_AK4 - `Rcon` is `8'h1` when in S0
    assume impl.Rcon([cyc_in 1]) == 8'h01

    # SANITY - Keytext handshake sanity check
    lemma kt_hs = (impl.kt_vld([cyc_in 1]) && impl.kt_rdy([cyc_in 1]))

    # DPV_LK1 - `rkey_vld` is high on all 11 cycles of the expansion
    # DPV_LK2 - `rkey` output matches the specification on all 11 cycles of the expansion
    for {set c 1} {$c <= $::LAST_CYCLE} {incr c} {
        set rk_idx [expr {$c - 1}]
        lemma rkey_vld_${rk_idx} = impl.rkey_vld([cyc_in $c])
        lemma rkey_eq_${rk_idx}  = (spec.RK_${rk_idx}(1) == impl.rkey([cyc_in $c]))
    }

    # DPV_LK3 - `rkey_last` is asserted on the last cycle of the expansion
    lemma rkey_last = impl.rkey_last([cyc_in $::LAST_CYCLE]);

    # DPV_LK4 - `keyexp_state` is non-S0 during key expansion and returns to S0 on completion
    for {set c 1} {$c < $::LAST_CYCLE} {incr c} {
        lemma active_state_$c = (impl.keyexp_state([cyc_out $c]) != 0)
    }
    lemma ret_idle = (impl.keyexp_state([cyc_out $::LAST_CYCLE]) == 0)

    # SANITY - `Rcon` should return to 1 in S0, this is proven by FPV (S0 -> Rcon == 1)
    lemma ret_rcon = (impl.Rcon([cyc_out $::LAST_CYCLE]) == 8'h01)
}

set_user_assumes_lemmas_procedure "ual"

compile_spec
compile_impl
compose

solveNB p1
proofwait

redirect -tee -file "${OUT_DIR}/proof_keyexp${AES_MODE}.txt" { listproof }
foreach l [concat ret_idle ret_rcon rkey_eq_0] {
	simcex $l -vcd "${OUT_DIR}/cex_keyexp${AES_MODE}_${l}.vcd"
}
