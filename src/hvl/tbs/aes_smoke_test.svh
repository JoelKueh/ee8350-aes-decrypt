// aes_smoke_test.svh
//
// Smoke test for the AES core tets.
//
class aes_smoke_test extends aes_base_test;
	`uvm_component_utils(aes_smoke_test)

	extern function new(string name = "aes_smoke_test", uvm_component parent = null);
	extern virtual task main_phase(uvm_phase phase);
endclass

function aes_smoke_test::new(string name = "aes_smoke_test", uvm_component parent = null);
	super.new(name, parent);
endfunction

task aes_smoke_test::main_phase(uvm_phase phase);
	phase.raise_objection(this);
	super.main_phase(phase);

	fork
		begin : main_thread
			aes_burst_vseq vseq;

			`uvm_info("AES_SMOKE_TEST", "starting transactions", UVM_NONE)
			vseq = aes_burst_vseq#()::type_id::create("vseq");
			vseq.ct_count = 1;
			vseq.start(env.vsqr);
			env.sb.wait_for_done();
			`uvm_info("AES_SMOKE_TEST", "transactions done", UVM_NONE)
		end
		begin : main_timeout
			#10us
			`uvm_fatal("AES_SMOKE_TEST", "timeout")
		end
	join_any
	disable fork;

	phase.drop_objection(this);
endtask
