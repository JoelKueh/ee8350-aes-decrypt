// aes_reset_test.svh
//
// Functional test for the AES core tets.
//

class aes_reset_test extends aes_base_test;
	`uvm_component_utils(aes_reset_test)

	int reset_count = 2;
	int ct_count = 3; // NOTE: burst must never finish before reset

	extern function new(string name = "aes_reset_test", uvm_component parent = null);
	extern virtual task main_phase(uvm_phase phase);
	extern virtual task run_reset_iteration();
endclass

function aes_reset_test::new(string name = "aes_reset_test", uvm_component parent = null);
	super.new(name, parent);
endfunction

task aes_reset_test::main_phase(uvm_phase phase);
	phase.raise_objection(this);
	super.main_phase(phase);

	fork
		begin : main_thread
			`uvm_info("AES_RESET_TEST", "starting reset iterations", UVM_NONE)
			repeat (reset_count) run_reset_iteration();
			`uvm_info("AES_RESET_TEST", "reset iterations done", UVM_NONE)
		end
		begin : main_timeout
			#1ms
			`uvm_fatal("AES_RESET_TEST", "timeout")
		end
	join_any
	disable fork;

	phase.drop_objection(this);
endtask

task aes_reset_test::run_reset_iteration();
	aes_burst_vseq vseq;

	// Send a sequence of transactions that is cancelled by warm reset.
	`uvm_info("AES_RESET_TEST", "starting mid-reset sequence", UVM_NONE)
	fork
		begin
			vseq = aes_burst_vseq#()::type_id::create("vseq");
			vseq.ct_count = ct_count;
			vseq.start(env.vsqr);
			env.sb.wait_for_done();
		end
		begin
			rst_bfm.wait_delay($urandom_range(20, 0));
			rst_bfm.do_reset();
		end
	join_any
	`uvm_info("RST_DBG", "2: exited mid-reset fork, killing vseq", UVM_NONE)

	// Kill the virtual sequencer and clear the scoreboard on reset.
	if (vseq != null) vseq.kill();
	disable fork;
	env.sb.clear();

	// Send a sequence of transactions to verify DUT state post-reset.
	`uvm_info("AES_RESET_TEST", "starting post-reset sequence", UVM_NONE)
	vseq = aes_burst_vseq#()::type_id::create("vseq");
	vseq.ct_count = ct_count;
	vseq.start(env.vsqr);

	`uvm_info("RST_DBG", "4: waiting for sb done", UVM_NONE)
	env.sb.wait_for_done();
	`uvm_info("RST_DBG", "5: iteration complete", UVM_NONE)
endtask
