// aes_reset_test.svh
//
// Functional test for the AES core tets.
//

class aes_reset_test extends aes_base_test;
	`uvm_component_utils(aes_reset_test)

	class reset_delay;
		randc int unsigned delay;
		constraint c_range { delay inside {[0:3*LATENCY+2]}; }
	endclass

	int reset_count = 500;
	int pre_rst_ct_count = 5;
	int post_rst_ct_count = 2;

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
	`uvm_info("AES_RESET_TEST", "starting mid-reset sequence", UVM_HIGH)

    // Disable Sbox coverage for transactions that could be cancelled by reset.
	aes_env_pkg::sbox_cov_en = 1'b0;

	fork
		begin
			vseq = aes_burst_vseq#()::type_id::create("vseq");
			vseq.ct_count = pre_rst_ct_count;
			vseq.fixed_delay = 20 - LATENCY;
			vseq.start(env.vsqr);
			env.sb.wait_for_done();
			`uvm_fatal("AES_RESET_TEST", "Burst vseq completed before reset")
		end
		begin
			int unsigned delay_cycles;
			if (!std::randomize(delay_cycles) with {
				delay_cycles dist {
					[ 0:20] :/ 50, // Target reset during KeyExpand
					[20:40] :/ 50  // Target reset during Decrypt
				};
			}) begin
				`uvm_fatal("AES_RESET_TEST", "Randomization failed for delay_cycles")
			end
			rst_bfm.wait_delay(delay_cycles);
			rst_bfm.do_reset();
		end
	join_any

	// Kill the virtual sequencer and clear the scoreboard on reset.
	if (vseq != null) vseq.kill();
	disable fork;
	env.sb.clear();

    // Resume Sbox coverage for checked post-reset transactions.
	aes_env_pkg::sbox_cov_en = 1'b1;

	// Send a sequence of transactions to verify DUT state post-reset.
	`uvm_info("AES_RESET_TEST", "starting post-reset sequence", UVM_HIGH)
	vseq = aes_burst_vseq#()::type_id::create("vseq");
	vseq.ct_count = post_rst_ct_count;
	vseq.fixed_delay = 0;
	vseq.start(env.vsqr);
	env.sb.wait_for_done();
endtask
