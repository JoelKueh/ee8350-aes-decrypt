// aes_func_test.svh
//
// Functional test for the AES core tets.
//

class aes_func_test extends aes_base_test;
	`uvm_component_utils(aes_func_test)

	int burst_count = 100000;

	extern function new(string name = "aes_func_test", uvm_component parent = null);
	extern virtual task main_phase(uvm_phase phase);
endclass

function aes_func_test::new(string name = "aes_func_test", uvm_component parent = null);
	super.new(name, parent);
endfunction

task aes_func_test::main_phase(uvm_phase phase);
	phase.raise_objection(this);
	super.main_phase(phase);

	fork
		begin : main_thread
			aes_vseq vseq;

			`uvm_info("AES_FUNC_TEST", "starting transactions", UVM_NONE)
			vseq = aes_vseq#()::type_id::create("vseq");
			vseq.burst_count = burst_count;
			vseq.start(env.vsqr);
			env.sb.wait_for_done();
			`uvm_info("AES_FUNC_TEST", "transactions done", UVM_NONE)
		end
		begin : main_timeout
			#1ms
			`uvm_fatal("AES_FUNC_TEST", "timeout")
		end
	join_any
	disable fork;

	phase.drop_objection(this);
endtask
