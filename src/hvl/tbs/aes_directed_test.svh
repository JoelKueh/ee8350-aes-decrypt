// aes_directed_test.svh
//
// Directed tests for the AES core tets.
//
class aes_directed_test extends aes_base_test;
	`uvm_component_utils(aes_directed_test)

	extern function new(string name = "aes_directed_test", uvm_component parent = null);
	extern virtual task main_phase(uvm_phase phase);
endclass

function aes_directed_test::new(string name = "aes_directed_test", uvm_component parent = null);
	super.new(name, parent);
endfunction

task aes_directed_test::main_phase(uvm_phase phase);
	phase.raise_objection(this);
	super.main_phase(phase);

	fork
		begin : main_thread
			localparam int NUM_VECS = 5;

			logic [127:0] ct_vecs[NUM_VECS] = '{
				128'h66b425b8_c5612902_f6c8ee5a_0f48b492,
				128'h66b425b8_c5612902_f6c8ee5a_0f48b492,
				128'h92b4480f_5aeec8f6_022961c5_b825b466,
				128'h0f48b492_f6c8ee5a_c5612902_66b425b8,
				128'hb825b466_022961c5_5aeec8f6_92b4480f
			};

			logic [127:0] kt_vecs[NUM_VECS] = '{
				128'h22d13917_f5ed6484_154b3c55_c398680c,
				128'hc398680c_154b3c55_f5ed6484_22d13917,
				128'h1739d122_8464edf5_553c4b15_0c6898c3,
				128'h22d13917_f5ed6484_154b3c55_c398680c,
				128'h0c6898c3_553c4b15_8464edf5_1739d122
			};

			`uvm_info("AES_DIRECTED_TEST", "starting transactions", UVM_NONE)

			for (int i = 0; i < NUM_VECS; i++) begin
				aes_vseq vseq;

				vseq = aes_vseq#()::type_id::create($sformatf("vseq_%0d", i));
				vseq.ct_count = 1;
				vseq.kt_count = 1;
				vseq.ct_items = new[1];
				vseq.kt_items = new[1];

				vseq.ct_items[0] = txt_item_t::type_id::create($sformatf("ct_item_%0d", i));
				vseq.ct_items[0].data = ct_vecs[i];

				vseq.kt_items[0] = key_item_t::type_id::create($sformatf("kt_item_%0d", i));
				vseq.kt_items[0].data = kt_vecs[i];
				vseq.random = 0;

				fork
					env.sb.wait_for_pt(1);
					vseq.start(env.vsqr);
				join
			end
		end
		begin : main_timeout
			#10us
			`uvm_fatal("AES_DIRECTED_TEST", "timeout")
		end
	join_any
	disable fork;

	phase.drop_objection(this);
endtask
