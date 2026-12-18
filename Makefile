# =============================================================================
# ee8350 — build system
# =============================================================================

SHELL       := /bin/zsh
.SHELLFLAGS := -o pipefail -c

# Basic Configuration
TOP_MODULE ?= aes_tb
UVM_TEST   ?= aes_smoke_test
BUILD_DIR  ?= build
AES_MODE   ?= 128
export AES_MODE

VCS_DIR    := $(BUILD_DIR)/vcs/$(TOP_MODULE)_$(AES_MODE)
VL_DIR     := $(BUILD_DIR)/vl/$(TOP_MODULE)_$(AES_MODE)

# Tooling Configuration
VCS        ?= vcs
VERILATOR  ?= verilator
VCF        ?= vcf
URG        ?= urg

# Regression & Coverage Configuration
AES_MODES     ?= 128 192 256
REGRESS_TESTS ?= aes_func_test aes_reset_test aes_kat_test
VCS_CM_FLAGS  := -cm line+cond+fsm+tgl+branch+assert
VCS_DESIGN_VDB := $(VCS_DIR)/simv.vdb
WAVES         ?= 0

# Source Directory Configuration
SPC_DIR := $(realpath src/model/codegen/lib/aes_$(AES_MODE)/standalone)
DPI_DIR := $(realpath src/model/codegen/dll)
DPV_DIR := $(realpath src/dpv)
FPV_DIR := $(realpath src/fpv)
HDL_DIR := $(realpath src/hdl)
HVL_DIR := $(realpath src/hvl)

# Include Directory Configuration
HVL_INC_DIRS := $(shell find $(HVL_DIR) -type d)

# DPI Source Configuration
DPI_DIRS := $(DPI_DIR)/Decrypt128 \
			$(DPI_DIR)/Decrypt192 \
			$(DPI_DIR)/Decrypt256
DPI_LIBS := $(DPI_DIR)/Decrypt128/libDecrypt128_dpi \
			$(DPI_DIR)/Decrypt192/libDecrypt192_dpi \
			$(DPI_DIR)/Decrypt256/libDecrypt256_dpi

# Source Filelist Configuration
SPC_SRCS := $(wildcard $(SPC_DIR)/*.cpp)
DPV_SRCS := $(DPV_DIR)/aes_decrypt_hector_top.cpp \
			$(DPV_DIR)/aes_keyexp_hector_top.cpp
FPV_SRCS := $(HVL_DIR)/envs/aes_pkg.sv \
            $(HVL_DIR)/tbs/aes_decrypt_sva.sv \
            $(HVL_DIR)/tbs/aes_keyexp_sva.sv \
            $(HVL_DIR)/tbs/aes_ksch_buffer_sva.sv \
            $(HVL_DIR)/tbs/aes_sva.sv \
            $(FPV_DIR)/aes_fpv_top.sv
HDL_SRCS := $(HDL_DIR)/generic/generic_muxfx.v \
            $(HDL_DIR)/gfmul.sv \
            $(HDL_DIR)/Sbox.sv \
            $(HDL_DIR)/InvSbox.sv \
            $(HDL_DIR)/RotWord.sv \
            $(HDL_DIR)/SubWord.sv \
            $(HDL_DIR)/InvAddRoundKey.sv \
            $(HDL_DIR)/InvShiftRows.sv \
            $(HDL_DIR)/InvSubBytes.sv \
            $(HDL_DIR)/InvMixCol_slice.sv \
            $(HDL_DIR)/InvMixColumns.sv \
            $(HDL_DIR)/KschBuffer.sv \
            $(HDL_DIR)/KeyExpand128.sv \
            $(HDL_DIR)/KeyExpand192.sv \
            $(HDL_DIR)/KeyExpand256.sv \
            $(HDL_DIR)/decrypt.sv \
            $(HDL_DIR)/aes_decrypt$(AES_MODE).sv
HVL_SRCS := $(HVL_DIR)/bfms/sync_reset_bfm.sv \
			$(HVL_DIR)/bfms/rv_if.sv \
			$(DPI_DIR)/Decrypt128/Decrypt128_dpi_pkg.sv \
            $(DPI_DIR)/Decrypt192/Decrypt192_dpi_pkg.sv \
            $(DPI_DIR)/Decrypt256/Decrypt256_dpi_pkg.sv \
			$(HVL_DIR)/envs/aes_pkg.sv \
			$(HVL_DIR)/envs/aes_env_pkg.sv \
			$(HVL_DIR)/tbs/aes_decrypt_sva.sv \
			$(HVL_DIR)/tbs/aes_keyexp_sva.sv \
			$(HVL_DIR)/tbs/aes_ksch_buffer_sva.sv \
			$(HVL_DIR)/tbs/aes_sva.sv \
			$(HVL_DIR)/tbs/aes_sbox_cov.sv \
			$(HVL_DIR)/tbs/aes_cov.sv \
			$(HVL_DIR)/tbs/aes_adapter.sv \
			$(HVL_DIR)/tbs/aes_test_pkg.sv \
			$(HVL_DIR)/tbs/aes_tb.sv

# Flags for including the different DPI modules
VCS_DPI_ARGS := -sv_lib $(DPI_DIR)/Decrypt128/libDecrypt128_dpi \
				-sv_lib $(DPI_DIR)/Decrypt192/libDecrypt192_dpi \
				-sv_lib $(DPI_DIR)/Decrypt256/libDecrypt256_dpi
VL_DPI_ARGS  := $(foreach d,$(DPI_DIRS),-L$(d)) \
				-Wl,--no-as-needed \
				$(foreach lib,$(DPI_LIBS),-l:$(notdir $(lib))) \
				$(foreach d,$(DPI_DIRS),-Wl,-rpath,$(d))

# Flags for running with different toolchains
UVM_VCS_HOME       := ${UVM_HOME}
UVM_VCS_ARGS       := -kdb -full64 $(VCS_CM_FLAGS) -Mupdate +v2k -sverilog -assert svaext \
					  -timescale=1ns/10ps +incdir+${UVM_VCS_HOME}/src ${UVM_VCS_HOME}/src/uvm.sv \
					  $(foreach d,$(HVL_INC_DIRS),+incdir+$(d)) \
					  ${UVM_VCS_HOME}/src/dpi/uvm_dpi.cc -CFLAGS -DVCS -l ${VCS_DIR}/compile.log \
					  -debug_access+all -Mdir=$(VCS_DIR)/csrc -o $(VCS_DIR)/simv
UVM_VERILATOR_HOME := ./subrepos/uvm-verilator
UVM_VERILATOR_ARGS := --binary --build -j 16 --timing --timescale 1ns/10ps --output-split 5000 \
					  --output-split-cfuncs 500 -MAKEFLAGS "OBJCACHE=ccache OPT_FAST=-O0 \
					  OPT_SLOW=-O0" -LDFLAGS "-fuse-ld=lld" -I${UVM_VERILATOR_HOME}/src \
					  $(foreach d,$(HVL_INC_DIRS),-I$(d)) \
					  ${UVM_VERILATOR_HOME}/src/uvm.sv ${UVM_VERILATOR_HOME}/src/dpi/uvm_dpi.cc \
					  -Wno-ASCRANGE --Mdir $(VL_DIR)/obj_dir -Wno-fatal -LDFLAGS "$(VL_DPI_ARGS)" \
					  --vpi --debugi-V3Param 9

.DEFAULT_GOAL := sim-vl
.PHONY: build-vcs sim-vcs merge-all regress-mode regress-all build-vl sim-vl \
        dpv-decrypt dpv-keyexp dpv-all fpv fpv-gui fpv-all \
        gen-formal gen-dpi clean

# ----- VCS -------------------------------------------------------------------

FSDB_FILE ?= $(VCS_DIR)/$(UVM_TEST).fsdb

build-vcs: $(HVL_SRCS) $(HDL_SRCS)
	@mkdir -p $(VCS_DIR)
	@printf '%s\n' \
		'// Include assertions under the testbench hierarchy' \
		'+tree aes_tb' \
		> $(VCS_DIR)/cov_assert_hier.cfg
	$(VCS) $(UVM_VCS_ARGS) +define+P_KEYLEN=$(AES_MODE) \
		-cm assert \
		-cm_assert_hier $(VCS_DIR)/cov_assert_hier.cfg \
		-cm_dir $(VCS_DESIGN_VDB) \
		$(HVL_SRCS) $(HDL_SRCS) -top $(TOP_MODULE)

sim-vcs: build-vcs
ifeq ($(WAVES),1)
	@printf 'fsdbDumpfile %s\nfsdbDumpvars 0 %s "+all"\nrun\nquit\n' \
		"$(FSDB_FILE)" "$(TOP_MODULE)" > $(VCS_DIR)/dump.tcl
	./$(VCS_DIR)/simv $(VCS_DPI_ARGS) $(VCS_CM_FLAGS) \
		-cm_dir $(VCS_DESIGN_VDB) \
		-cm_name $(UVM_TEST) \
		+UVM_TESTNAME=$(UVM_TEST) \
		-l $(VCS_DIR)/$(UVM_TEST).log \
		-ucli -do $(VCS_DIR)/dump.tcl
else
	./$(VCS_DIR)/simv $(VCS_DPI_ARGS) $(VCS_CM_FLAGS) \
		-cm_dir $(VCS_DESIGN_VDB) \
		-cm_name $(UVM_TEST) \
		+UVM_TESTNAME=$(UVM_TEST) \
		-l $(VCS_DIR)/$(UVM_TEST).log
endif

regress-mode: build-vcs
	@rm -rf $(VCS_DESIGN_VDB)/snps/coverage/db/testdata $(VCS_DIR)/urgReport
	@failed=0; \
	for test in $(REGRESS_TESTS); do \
		echo "=== [AES-$(AES_MODE)] Running $$test ==="; \
		$(MAKE) --no-print-directory sim-vcs AES_MODE=$(AES_MODE) UVM_TEST=$$test WAVES=$(WAVES) || failed=1; \
		log="$(VCS_DIR)/$$test.log"; \
		if grep -qE '^(UVM_ERROR|UVM_FATAL) +[^:]|UVM_(ERROR|FATAL) *: *[1-9]|^Error-' "$$log"; then \
			printf '\033[1;31m'; \
			echo "============================================================"; \
			echo "FAIL: [AES-$(AES_MODE)] $$test ($$log)"; \
			echo "============================================================"; \
			grep -nE '^(UVM_ERROR|UVM_FATAL) +[^:]|UVM_(ERROR|FATAL) *: *[1-9]|^Error-' "$$log"; \
			printf '\033[0m'; \
			failed=1; \
		fi; \
	done; \
	if [ $$failed -ne 0 ]; then \
		printf '\033[1;31m=== [AES-$(AES_MODE)] REGRESSION FAILED ===\033[0m\n'; \
		exit 1; \
	fi
	$(URG) -full64 \
		-dir $(VCS_DESIGN_VDB) \
		-format both -show tests \
		-report $(VCS_DIR)/urgReport
	@echo "=== [AES-$(AES_MODE)] Report: $(VCS_DIR)/urgReport/dashboard.html ==="

regress-all:
	@failed_modes=""; \
	for mode in $(AES_MODES); do \
		$(MAKE) --no-print-directory regress-mode AES_MODE=$$mode WAVES=$(WAVES) || failed_modes="$$failed_modes $$mode"; \
	done; \
	if [ -n "$$failed_modes" ]; then \
		printf '\033[1;31m============================================================\n'; \
		echo "REGRESS-ALL FAILED FOR MODES:$$failed_modes"; \
		echo "============================================================"; \
		printf '\033[0m'; \
		exit 1; \
	fi; \
	printf '\033[1;32m=== REGRESS-ALL PASSED (modes: $(AES_MODES)) ===\033[0m\n'

# ----- Verilator -------------------------------------------------------------

build-vl: $(HVL_SRCS) $(HDL_SRCS)
	@mkdir -p $(VL_DIR)
	@$(VERILATOR) $(UVM_VERILATOR_ARGS) $(HDL_SRCS) $(HVL_SRCS) --top-module $(TOP_MODULE)

sim-vl: build-vl
	@./$(VL_DIR)/obj_dir/V$(TOP_MODULE) +UVM_TESTNAME=$(UVM_TEST) | tee $(VL_DIR)/$(UVM_TEST).log


# ----- VCF / DPV ----------------------------------------------------------

DPV_BUILD_DIR := $(BUILD_DIR)/vcf/dpv_$(AES_MODE)

dpv-decrypt:
	@mkdir -p $(DPV_BUILD_DIR)/decrypt
	@cd "$(DPV_BUILD_DIR)/decrypt" && \
	SPC_DIR="$(SPC_DIR)" SPC_SRCS="$(SPC_SRCS)" DPV_SRCS="$(DPV_SRCS)" HDL_SRCS="$(HDL_SRCS)" \
	$(VCF) -fmode DPV -batch -output_log_file vcf_decrypt.log \
		-f $(realpath ./src/dpv/run_hector_decrypt.tcl)

dpv-keyexp:
	@mkdir -p $(DPV_BUILD_DIR)/keyexp
	@cd "$(DPV_BUILD_DIR)/keyexp" && \
	SPC_DIR="$(SPC_DIR)" SPC_SRCS="$(SPC_SRCS)" DPV_SRCS="$(DPV_SRCS)" HDL_SRCS="$(HDL_SRCS)" \
	$(VCF) -fmode DPV -batch -output_log_file vcf_keyexp.log \
		-f $(realpath ./src/dpv/run_hector_keyexp.tcl)

dpv-all:
	@failed_runs=""; \
	for mode in $(AES_MODES); do \
		echo "=== [AES-$$mode] Running DPV decrypt ==="; \
		$(MAKE) --no-print-directory dpv-decrypt AES_MODE=$$mode || \
			failed_runs="$$failed_runs AES-$$mode/decrypt"; \
		echo "=== [AES-$$mode] Running DPV key expansion ==="; \
		$(MAKE) --no-print-directory dpv-keyexp AES_MODE=$$mode || \
			failed_runs="$$failed_runs AES-$$mode/keyexp"; \
	done; \
	if [ -n "$$failed_runs" ]; then \
		printf '\033[1;31m============================================================\n'; \
		echo "DPV-ALL FAILED:"; \
		echo "$$failed_runs"; \
		echo "============================================================"; \
		printf '\033[0m'; \
		exit 1; \
	fi; \
	printf '\033[1;32m=== DPV-ALL PASSED (modes: $(AES_MODES)) ===\033[0m\n'


# ----- VCF / FPV -------------------------------------------------------------

FPV_BUILD_DIR := $(BUILD_DIR)/vcf/fpv_$(AES_MODE)

fpv:
	@mkdir -p $(FPV_BUILD_DIR)
	@cd "$(FPV_BUILD_DIR)" && \
	FPV_SRCS="$(FPV_SRCS)" HDL_SRCS="$(HDL_SRCS)" HVL_INC_DIRS="$(HVL_INC_DIRS)" \
	$(VCF) -fmode FPV -batch -output_log_file vcf_fpv_$(AES_MODE).log \
		-f $(realpath ./src/fpv/run_fpv.tcl)

fpv-gui:
	@mkdir -p $(FPV_BUILD_DIR)
	@cd "$(FPV_BUILD_DIR)" && \
	FPV_SRCS="$(FPV_SRCS)" HDL_SRCS="$(HDL_SRCS)" HVL_INC_DIRS="$(HVL_INC_DIRS)" \
	$(VCF) -fmode FPV -gui -output_log_file vcf_fpv_$(AES_MODE).log \
		-f $(realpath ./src/fpv/run_fpv.tcl) &

fpv-all:
	@failed_modes=""; \
	for mode in $(AES_MODES); do \
		echo "=== [AES-$$mode] Running FPV ==="; \
		$(MAKE) --no-print-directory fpv AES_MODE=$$mode || failed_modes="$$failed_modes $$mode"; \
	done; \
	if [ -n "$$failed_modes" ]; then \
		printf '\033[1;31m============================================================\n'; \
		echo "FPV-ALL FAILED FOR MODES:$$failed_modes"; \
		echo "============================================================"; \
		printf '\033[0m'; \
		exit 1; \
	fi; \
	printf '\033[1;32m=== FPV-ALL PASSED (modes: $(AES_MODES)) ===\033[0m\n'

# ----- Codegen ---------------------------------------------------------------

gen-formal:
	cd src/model && cd "$$(pwd -P)" && QT_QPA_PLATFORM=offscreen matlab -batch "gen_formal"

gen-dpi:
	cd src/model && cd "$$(pwd -P)" && QT_QPA_PLATFORM=offscreen matlab -batch "gen_dpi"

# ----- Lint/Ctags ------------------------------------------------------------

LINT_FILE ?= ./$(BUILD_DIR)/lint.vc
CTAGS := /usr/bin/ctags

tags:
	$(CTAGS) -R \
		--languages=SystemVerilog \
		--langmap=SystemVerilog:.sv.svh.v.vh \
		--systemverilog-kinds=+all \
		--extras=+q \
		--fields=+iaS \
		--exclude=$(BUILD_DIR) \
		--exclude=refs \
		--exclude=docs \
		-f tags \
		src $(UVM_HOME)/src
	@echo "Generated tags"

lint-file:
	@mkdir -p $(BUILD_DIR)
	@( \
		printf "%s\n" \
			"--timing" \
			"--timescale 1ns/10ps" \
			"-Wno-fatal" \
			"+incdir+$(UVM_HOME)/src"; \
		find $(HDL_DIR) $(HVL_DIR) -type d -exec printf "+incdir+%s\n" {} +; \
		printf "%s\n" \
			"$(UVM_HOME)/src/uvm.sv" \
			$(HDL_SRCS) \
			$(HVL_SRCS); \
	) > $(LINT_FILE)
	@echo "Generated $(LINT_FILE)"

# ----- Cleanup ---------------------------------------------------------------

clean:
	@case "$(BUILD_DIR)" in \
		""|/|.|..|./) echo "Error: Refusing to rm -rf '$(BUILD_DIR)'" >&2; exit 1 ;; \
	esac
	rm -rf "$(BUILD_DIR)"
