# =============================================================================
# Synopsys VCF DPV (HECTOR) Runner for AES Encryption Core
# Usage:
# 	PROOF={Decrypt/KeyExpand} AES_MODE={128/192/256} \
# 		vcf -fmode DPV -batch -f scripts/run_hector.tcl
# =============================================================================

set SPC_DIR  $::env(SPC_DIR)
set SPC_SRCS $::env(SPC_SRCS)
set DPV_SRCS $::env(DPV_SRCS)
set HDL_SRCS $::env(HDL_SRCS)
set AES_MODE $::env(AES_MODE)

set AES_TOP  "aes_decrypt${AES_MODE}"
set OUT_DIR  "build/vcf"
file mkdir $OUT_DIR

# Map AES_MODE to the particular width cycle parameters
if {$AES_MODE eq "128"} {
	set NUM_ROUNDS 10
	set KT_CYCLE   2
	set CT_CYCLE   13
	set PT_CYCLE   24
} elseif {$AES_MODE eq "192"} {
	set NUM_ROUNDS 12
	set KT_CYCLE   2
	set CT_CYCLE   15
	set PT_CYCLE   28
} elseif {$AES_MODE eq "256"} {
	set NUM_ROUNDS 14
	set KT_CYCLE   2
	set CT_CYCLE   17
	set PT_CYCLE   32
} else {
	error "Unsupported AES_MODE=$AES_MODE (use 128, 192, or 256)"
}

# HECTOR uses number of edges and not cycles.
proc cyc_in  {n} { expr {2 * $n - 1} }; # Odd phase: drive inputs
proc cyc_out {n} { expr {2 * $n} };     # Even phase: observe outputs

proc compile_spec {} {
	create_design -name spec -top hector_wrapper
	cppan -m64 -I$::SPC_DIR -DAES_NUM_ROUNDS=$::NUM_ROUNDS {*}$::SPC_SRCS {*}$::DPV_SRCS
	compile_design spec
}

proc compile_impl {} {
	create_design -name impl -top $::AES_TOP -clock clk
	vcs -sverilog -timescale=1ns/10ps {*}$::HDL_SRCS
	compile_design impl
}

set SUB_LEMMAS {}

proc ual {} {
	global SUB_LEMMAS
	set SUB_LEMMAS {}

	# Drive rst, kt_vld, and ct_vld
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

	# Assume matching inputs
	assume spec.K(1) == impl.kt([cyc_in  $::KT_CYCLE])
	assume spec.K(1) == impl.kt([cyc_out $::KT_CYCLE])
	assume spec.C(1) == impl.ct([cyc_in  $::CT_CYCLE])
	assume spec.C(1) == impl.ct([cyc_out $::CT_CYCLE])

	# Sub-lemmas: Round Keys (RK_0 .. RK_NUM_ROUNDS)
	lemma rk_0_eq = (spec.RK_0(1) == impl.rkey_keyexp([cyc_in $::KT_CYCLE]))
	lappend SUB_LEMMAS rk_0_eq

	for {set r 1} {$r <= $::NUM_ROUNDS} {incr r} {
		set c [expr {$::KT_CYCLE + $r - 1}]
		set lname "rk_${r}_eq"
		lemma $lname = (spec.RK_${r}(1) == impl.rkey_keyexp([cyc_out $c]))
		lappend SUB_LEMMAS $lname
	}

	# Sub-lemmas: Intermediate Decryption States (STATE_0 .. STATE_NUM_ROUNDS-1)
	for {set r 0} {$r < $::NUM_ROUNDS} {incr r} {
		set c [expr {$::CT_CYCLE + $r}]
		set lname "state_${r}_eq"
		lemma $lname = (spec.STATE_${r}(1) == impl.decrypt_u.State([cyc_out $c]))
		lappend SUB_LEMMAS $lname
	}

	# Sanity checks & final plaintext lemma
	lemma kt_accepted = (impl.kt_rdy([cyc_in  $::KT_CYCLE]) == 1)
	lemma ct_accepted = (impl.ct_rdy([cyc_in  $::CT_CYCLE]) == 1)
	lemma pt_valid    = (impl.pt_vld([cyc_out $::PT_CYCLE]) == 1)
	lemma pt_eq       = (spec.P(1) == impl.pt([cyc_out $::PT_CYCLE]))
}

set_user_assumes_lemmas_procedure "ual"

compile_spec
compile_impl
compose

solveNB p1
proofwait

redirect -tee -file "proof_decrypt${AES_MODE}.txt" { listproof }
foreach l [concat $SUB_LEMMAS kt_accepted ct_accepted pt_valid pt_eq] {
	simcex $l -vcd "cex_decrypt${AES_MODE}_${l}.vcd"
}
exit
