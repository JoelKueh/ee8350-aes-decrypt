// aes_reset_test.svh
//
// Functional test for the AES core tets.
//

class aes_reset_test extends aes_base_test;
	`uvm_component_utils(aes_reset_test)

	int reset_cnt = 1000;
	int burst_cnt = 10;

	extern function new(string name = "aes_reset_test", uvm_component parent = null);
	extern virtual task main_phase(uvm_phase phase);

	extern virtual task run_reset_iteration();
	extern virtual task do_reset();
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
			repeat (reset_cnt) run_reset_iteration();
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
	aes_vseq vseq;

	// Send a sequence of transactions that is cancelled by warm reset.
	`uvm_info("AES_RESET_TEST", "starting mid-reset sequence", UVM_HIGH)
	fork
		begin
			vseq = aes_vseq#()::type_id::create("vseq");
			vseq.burst_count = burst_count;
			vseq.start(env.vsqr);
			env.sb.wait_for_done();
		end
		begin
			do_reset();
		end
	join

	// Abort the sequence if reset happened before it is finished.
	vseq.kill();
	env.vsqr.ct_sqr.stop_sequences();
	env.vsqr.kt_sqr.stop_sequences();
	env.sb.clear();

	// Send a sequence of transactions to verify DUT state post-reset.
	`uvm_info("AES_RESET_TEST", "starting post-reset sequence", UVM_HIGH)
	vseq = aes_vseq#()::type_id::create("vseq");
	vseq.burst_count = burst_count;
	vseq.start(env.vsqr);
	env.sb.wait_for_done();
endtask
