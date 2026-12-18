# =============================================================================
# VC Formal FPV Runner for the AES Core
# =============================================================================

set HDL_SRCS $::env(HDL_SRCS)
set FPV_SRCS $::env(FPV_SRCS)
set AES_MODE $::env(AES_MODE)
set HVL_INC_DIRS $::env(HVL_INC_DIRS)

if {$AES_MODE ne "128" && $AES_MODE ne "192" && $AES_MODE ne "256"} {
    error "Unsupported AES_MODE=$AES_MODE (use 128, 192, or 256)"
}

set INC_FLAGS ""
foreach d $HVL_INC_DIRS {
    append INC_FLAGS " +incdir+$d"
}

set_fml_appmode FPV

# Compile the design
analyze -format sverilog -vcs "+define+FORMAL +define+P_KEYLEN=$AES_MODE $INC_FLAGS" [concat $HDL_SRCS $FPV_SRCS]
elaborate aes_fpv_top -sva

# Handle clock and reset
create_clock clk -period 100
create_reset rst -sense high

sim_run -stable
sim_save_reset

# Run formal verification
snip_drive aes_fpv_top.dut_${AES_MODE}.dut.KschBuffer_u.rkey_in
set_fml_var fml_max_time 1H
check_fv -block

# Write results
redirect -tee -file "${OUT_DIR}/proof_fpv_${AES_MODE}.txt" { report_fv -list }
