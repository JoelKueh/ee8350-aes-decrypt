# =============================================================================
# VC Formal FPV Runner for the AES Core
# =============================================================================

set HDL_SRCS $::env(HDL_SRCS)
set FPV_SRCS $::env(FPV_SRCS)
set AES_MODE $::env(AES_MODE)

if {$AES_MODE ne "128" && $AES_MODE ne "192" && $AES_MODE ne "256"} {
    error "Unsupported AES_MODE=$AES_MODE (use 128, 192, or 256)"
}

set_fml_appmode FPV

# Compile the design
analyze -format sverilog -vcs "-ntb_opts uvm +define+AES_MODE=$AES_MODE" [concat $HDL_SRCS $FPV_SRCS]
elaborate aes_fpv_top -sva

# Handle clock and reset
create_clock clk -period 100
create_reset rst -sense high

sim_run -stable
sim_save_reset

# Run formal verification
check_fv -block

# Write results
redirect -tee -file "${OUT_DIR}/proof_fpv_${AES_MODE}.txt" { report_fv -list }
