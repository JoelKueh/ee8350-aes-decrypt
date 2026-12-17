// aes_base_test.svh
//
// Base test for all AES decryption tets. Performs common configuration and setup.
//
class aes_base_test extends uvm_test;
	`uvm_component_utils(aes_base_test)

	virtual sync_reset_bfm rst_bfm;
	aes_env env;

	extern function new(string name = "aes_base_test", uvm_component parent = null);
	extern virtual function void build_phase(uvm_phase phase);
	extern virtual function void connect_phase(uvm_phase phase);
	extern virtual task reset_phase(uvm_phase phase);
endclass

function aes_base_test::new(string name = "aes_base_test", uvm_component parent = null);
	super.new(name, parent);
endfunction

function void aes_base_test::build_phase(uvm_phase phase);
	super.build_phase(phase);

	env = aes_env::type_id::create("env", this);

	uvm_config_db#(bit)::set(this, "env.ct_agent*", "is_mstr", 1'b1);
	uvm_config_db#(bit)::set(this, "env.kt_agent*", "is_mstr", 1'b1);
	uvm_config_db#(bit)::set(this, "env.pt_agent*", "is_mstr", 1'b0);

	if (!uvm_config_db#(virtual sync_reset_bfm)::get(this, "", "rst_bfm", rst_bfm)) begin
		`uvm_fatal("AES_ENV", "uvm_config_db::get failed for rst_bfm")
	end
endfunction

function void aes_base_test::connect_phase(uvm_phase phase);
	super.connect_phase(phase);
endfunction

task aes_base_test::reset_phase(uvm_phase phase);
	phase.raise_objection(this);
	super.reset_phase(phase);

	rst_bfm.drive(1);
	env.ct_agent.drv.rv_vif.reset_mstr_signals();
	env.kt_agent.drv.rv_vif.reset_mstr_signals();
	env.pt_agent.drv.rv_vif.reset_slv_signals();
	env.sb.clear();

	#10ns
	rst_bfm.drive(0);

	phase.drop_objection(this);
endtask
