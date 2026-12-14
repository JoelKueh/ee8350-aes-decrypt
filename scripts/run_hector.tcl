# =============================================================================
# Synopsys VCF DPV (HECTOR) Runner for AES Decryption Core
# Usage:
#   AES_MODE={128/192/256} PROOF_MODE={lemma/cutpoint} \
#   SCHED_MODE={strict/generic} STAGE={all/keyexp/decrypt} \
#       vcf -fmode DPV -batch -f scripts/run_hector.tcl
# =============================================================================

set SPC_DIR    $::env(SPC_DIR)
set SPC_SRCS   $::env(SPC_SRCS)
set DPV_SRCS   $::env(DPV_SRCS)
set HDL_SRCS   $::env(HDL_SRCS)
set AES_MODE   $::env(AES_MODE)
set MAX_CYCLE  $::env(MAX_CYCLE)

set PROOF_MODE [expr {[info exists ::env(PROOF_MODE)] ? $::env(PROOF_MODE) : "cutpoint"}]
set SCHED_MODE [expr {[info exists ::env(SCHED_MODE)] ? $::env(SCHED_MODE) : "strict"}]
set STAGE      [expr {[info exists ::env(STAGE)]      ? $::env(STAGE)      : "all"}]

set AES_TOP    "aes_decrypt${AES_MODE}"
set OUT_DIR    "build/vcf"
file mkdir $OUT_DIR

# Map AES_MODE to round count and strict-schedule cycle parameters
if {$AES_MODE eq "128"} {
	set NUM_ROUNDS 10
	set LATENCY    11
} elseif {$AES_MODE eq "192"} {
	set NUM_ROUNDS 12
	set LATENCY    13
} elseif {$AES_MODE eq "256"} {
	set NUM_ROUNDS 14
	set LATENCY    15
} else {
	error "Unsupported AES_MODE=$AES_MODE (use 128, 192, or 256)"
}

# HECTOR uses half-cycle phases (edges) rather than full clock cycles
proc cyc_pos {c} { expr {2 * $c - 1} }; # posedge phase (odd phase)
proc cyc_neg {c} { expr {2 * $c} };     # negedge phase (even phase)

# Helper functions for identifying if a phase corresponds to low or high clock
proc is_pos {p} { expr {($p % 2) == 1} }; # posedge phase (odd phase)
proc is_neg {p} { expr {($p % 2) == 0} }; # negedge phase (even phase)

# Helper function to compile the specification
proc compile_spec {} {
	create_design -name spec -top hector_wrapper
	cppan -m64 -I$::SPC_DIR -DAES_NUM_ROUNDS=$::NUM_ROUNDS {*}$::SPC_SRCS {*}$::DPV_SRCS
	compile_design spec
}

# Helper function to compile the implementation
proc compile_impl {} {
	create_design -name impl -top $::AES_TOP -clock clk
	vcs -sverilog -timescale=1ns/10ps {*}$::HDL_SRCS
	set_cutpoint rkey_decrypt
	set_cutpoint decrypt_u.State
	compile_design impl
}

# Procedure for running the proof with cutpoints and generic input schedule
proc ual_generic {} {
	global SUB_LEMMAS
	set SUB_LEMMAS {}

	set max_phase [cyc_neg $::MAX_CYCLES]
	set phase_latency [cyc_neg $::LATENCY]

	# Synchronous reset on cycle 1
	assume impl.rst([cyc_pos 1]) == 1
	assume impl.rst([cyc_neg 1]) == 1
	for {set c 2} {$c <= $::MAX_CYCLES} {incr c} {
		assume impl.rst([cyc_pos $c]) == 0
		assume impl.rst([cyc_neg $c]) == 0
	}

	# Inputs only change on negedge for counterexample readability
	for {set c 1} {$c <= $::MAX_CYCLES} {incr c} {
		set pos [cyc_pos $c]
		set neg [cyc_neg $c]
		assume impl.kt_vld($pos) == impl.kt_vld($pos)
		assume impl.ct_vld($pos) == impl.ct_vld($pos)
		assume impl.kt($pos)     == impl.kt($pos)
		assume impl.ct($pos)     == impl.ct($pos)
	}

	# Capture the last keytext handshake into the spec input
	set seen_later_kt = ""
	for {set c [expr {$c_ct - 1}]} {$c >= $c_start} {incr c -1} {
		set p_kt [cyc_pre $c]
	}

	for {set p 3} {$p <= } {incr p} {
		assume impl.rst($p) == 0

		# Bind the key whenever a transfer occurs on a posedge
		if {[is_pos $p]} {
			assume ((impl.kt_vld($p) == 1) && (imple.kt_rdy($p) == 1)) -> \
				(imple.kt($p) == spec.K(1))
		}

		# When ciphertext is asserted, check plaintext against the bound keytext
		set p_out [expr {$p + $phase_latency}]
		if {[is_pos $p]} && ($p_out <= $max_phase)} {
			set lname "pt_latency_p${p}"
			lemma $lname = (((impl.ct_vld($p) == 1) && (imple.ct_rdy($p) == 1)) -> \
				(impl.pt_vld($p_out) == 1)
		}
	}

	assume impl.kt_vld([cyc_in  1]) == 0
	assume impl.kt_vld([cyc_out 1]) == 0
	assume impl.ct_vld([cyc_in  1]) == 0
	assume impl.ct_vld([cyc_out 1]) == 0
}

# =============================================================================
# Input/Output Schedules
# =============================================================================

proc ual_strict {} {
	for {set c 1} {$c <= $::PT_CYCLE} {incr c} {
		set rst_v [expr {$c == 1 ? 1 : 0}]
		set kt_v  [expr {$c == $::KT_CYCLE ? 1 : 0}]
		set ct_v  [expr {$c == $::CT_CYCLE ? 1 : 0}]

		assume impl.rst(   [cyc_in  $c]) == $rst_v
		assume impl.rst(   [cyc_out $c]) == $rst_v
		assume impl.kt_vld([cyc_in  $c]) == $kt_v
		assume impl.kt_vld([cyc_out $c]) == $kt_v
		assume impl.ct_vld([cyc_in  $c]) == $ct_v
		assume impl.ct_vld([cyc_out $c]) == $ct_v
	}

	assume spec.K(1) == impl.kt([cyc_in  $::KT_CYCLE])
	assume spec.K(1) == impl.kt([cyc_out $::KT_CYCLE])
	assume spec.C(1) == impl.ct([cyc_in  $::CT_CYCLE])
	assume spec.C(1) == impl.ct([cyc_out $::CT_CYCLE])
}

proc ual_generic {} {
	assume impl.rst([cyc_in  1]) == 1
	assume impl.rst([cyc_out 1]) == 1
	assume impl.kt_vld([cyc_in  1]) == 0
	assume impl.kt_vld([cyc_out 1]) == 0
	assume impl.ct_vld([cyc_in  1]) == 0
	assume impl.ct_vld([cyc_out 1]) == 0

	for {set c 2} {$c <= $::MAX_CYCLE} {incr c} {
		set ci [cyc_in  $c]
		set co [cyc_out $c]

		assume impl.rst($ci) == 0
		assume impl.rst($co) == 0

		assume impl.kt_vld($co) == impl.kt_vld($ci)
		assume impl.ct_vld($co) == impl.ct_vld($ci)
		assume impl.kt($co)     == impl.kt($ci)
		assume impl.ct($co)     == impl.ct($ci)

		assume (impl.kt_vld($ci) == 1) -> (impl.kt_rdy($ci) == 1)
		assume (impl.ct_vld($ci) == 1) -> (impl.ct_rdy($ci) == 1)

		assume (impl.kt_vld($ci) == 1) -> (impl.kt($ci) == spec.K(1))
		assume (impl.ct_vld($ci) == 1) -> (impl.ct($ci) == spec.C(1))
	}
}

# =============================================================================
# Proof Strategies (Lemma vs. Cutpoint)
# =============================================================================

proc ual_lemma {} {
	global SUB_LEMMAS
	set SUB_LEMMAS {}

	ual_${::SCHED_MODE}

	if {$::SCHED_MODE eq "strict"} {
		if {$::STAGE eq "all" || $::STAGE eq "keyexp"} {
			lemma rk_0_eq = (spec.RK_0(1) == impl.rkey_keyexp([cyc_in $::KT_CYCLE]))
			lappend SUB_LEMMAS rk_0_eq

			for {set r 1} {$r <= $::NUM_ROUNDS} {incr r} {
				set c [expr {$::KT_CYCLE + $r - 1}]
				set lname "rk_${r}_eq"
				lemma $lname = (spec.RK_${r}(1) == impl.rkey_keyexp([cyc_out $c]))
				lappend SUB_LEMMAS $lname
			}

			lemma kt_accepted = (impl.kt_rdy([cyc_in $::KT_CYCLE]) == 1)
			lappend SUB_LEMMAS kt_accepted
		}

		if {$::STAGE eq "all" || $::STAGE eq "decrypt"} {
			for {set r 0} {$r < $::NUM_ROUNDS} {incr r} {
				set c [expr {$::CT_CYCLE + $r}]
				set lname "state_${r}_eq"
				lemma $lname = (spec.STATE_${r}(1) == impl.decrypt_u.State([cyc_out $c]))
				lappend SUB_LEMMAS $lname
			}

			lemma ct_accepted = (impl.ct_rdy([cyc_in  $::CT_CYCLE]) == 1)
			lemma pt_valid    = (impl.pt_vld([cyc_out $::PT_CYCLE]) == 1)
			lemma pt_eq       = (spec.P(1) == impl.pt([cyc_out $::PT_CYCLE]))
			lappend SUB_LEMMAS ct_accepted pt_valid pt_eq
		}
	} else {
		for {set c 2} {$c <= $::MAX_CYCLE} {incr c} {
			set co [cyc_out $c]
			set lname "pt_eq_c${c}"
			lemma $lname = ((impl.pt_vld($co) == 1) -> (spec.P(1) == impl.pt($co)))
			lappend SUB_LEMMAS $lname
		}
	}
}

proc ual_cutpoint {} {
	global SUB_LEMMAS
	set SUB_LEMMAS {}

	ual_${::SCHED_MODE}

	if {$::SCHED_MODE eq "strict"} {
		# 1. KeyExpand128 lemmas (RK_0 .. RK_N)
		if {$::STAGE eq "all" || $::STAGE eq "keyexp"} {
			lemma rk_0_eq = (spec.RK_0(1) == impl.rkey_keyexp([cyc_in $::KT_CYCLE]))
			lappend SUB_LEMMAS rk_0_eq

			for {set r 1} {$r <= $::NUM_ROUNDS} {incr r} {
				set c [expr {$::KT_CYCLE + $r - 1}]
				set lname "rk_${r}_eq"
				lemma $lname = (spec.RK_${r}(1) == impl.rkey_keyexp([cyc_out $c]))
				lappend SUB_LEMMAS $lname
			}

			lemma kt_accepted = (impl.kt_rdy([cyc_in $::KT_CYCLE]) == 1)
			lappend SUB_LEMMAS kt_accepted
		}

		# 2. Cut rkey_decrypt & decrypt_u.State for round-by-round decryption proof
		if {$::STAGE eq "all" || $::STAGE eq "decrypt"} {
			# Decouple decrypt_u from KeyExpand/KschBuffer (RK_N down to RK_0)
			for {set r 0} {$r <= $::NUM_ROUNDS} {incr r} {
				set rk_idx [expr {$::NUM_ROUNDS - $r}]
				set c      [expr {$::CT_CYCLE + $r}]

				if {$::STAGE eq "all"} {
					set lname "rkey_dec_${rk_idx}_eq"
					lemma $lname = (spec.RK_${rk_idx}(1) == impl.rkey_decrypt([cyc_in $c]))
					lappend SUB_LEMMAS $lname
				}

				cutpoint cp_spec_rk_${rk_idx} = spec.CP_RK_${rk_idx}(1)
				cutpoint cp_impl_rk_${rk_idx} = impl.rkey_decrypt([cyc_in $c])
				assume cp_spec_rk_${rk_idx} == cp_impl_rk_${rk_idx}
			}

			# Cut intermediate decryption states (STATE_0 .. STATE_{N-1})
			for {set r 0} {$r < $::NUM_ROUNDS} {incr r} {
				set c      [expr {$::CT_CYCLE + $r}]
				set c_next [expr {$c + 1}]
				set lname  "state_${r}_eq"

				lemma $lname = (spec.STATE_${r}(1) == impl.decrypt_u.State([cyc_out $c]))
				lappend SUB_LEMMAS $lname

				cutpoint cp_spec_state_${r} = spec.CP_STATE_${r}(1)
				cutpoint cp_impl_state_${r} = impl.decrypt_u.State([cyc_in $c_next])
				assume cp_spec_state_${r} == cp_impl_state_${r}
			}

			lemma ct_accepted = (impl.ct_rdy([cyc_in  $::CT_CYCLE]) == 1)
			lemma pt_valid    = (impl.pt_vld([cyc_out $::PT_CYCLE]) == 1)
			lemma pt_eq       = (spec.P(1) == impl.pt([cyc_out $::PT_CYCLE]))
			lappend SUB_LEMMAS ct_accepted pt_valid pt_eq
		}
	} else {
		for {set c 2} {$c <= $::MAX_CYCLE} {incr c} {
			set co [cyc_out $c]
			set lname "pt_eq_c${c}"
			lemma $lname = ((impl.pt_vld($co) == 1) -> (spec.P(1) == impl.pt($co)))
			lappend SUB_LEMMAS $lname
		}
	}
}

# =============================================================================
# Execution
# =============================================================================

set_user_assumes_lemmas_procedure "ual_${PROOF_MODE}"

compile_spec
compile_impl
compose

set t_start [clock seconds]
solveNB p_${PROOF_MODE}_${SCHED_MODE}_${STAGE}
proofwait
set t_elapsed [expr {[clock seconds] - $t_start}]
puts "Proof p_${PROOF_MODE}_${SCHED_MODE}_${STAGE} elapsed time: ${t_elapsed} sec"

set tag "decrypt${AES_MODE}_${PROOF_MODE}_${SCHED_MODE}_${STAGE}"
redirect -tee -file "proof_${tag}.txt" { listproof }

foreach l $SUB_LEMMAS {
	if {[catch {simcex $l -vcd "cex_${tag}_${l}.vcd"} err]} {
		# simcex will error if the proof passed.
	}
}
exit
