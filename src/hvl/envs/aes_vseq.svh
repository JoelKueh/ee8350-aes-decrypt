// aes_vseq.svh
//
// Top-level virtual sequence for verifying the AES core. Contains text streams for
// the PT and CT interfaces.
//

class aes_vseq#(
	type CT_ITEM = txt_item_t,
	type KT_ITEM = key_item_t
) extends uvm_sequence;
	int burst_count;

	`uvm_declare_p_sequencer(aes_vsqr#(CT_ITEM, KT_ITEM))
	`uvm_object_param_utils_begin(aes_vseq#(CT_ITEM, KT_ITEM))
		`uvm_field_int(burst_count, UVM_DEFAULT)
	`uvm_object_utils_end

	extern function new(string name = "aes_vseq");
	extern task body();
endclass

// Constructor: Creates a new virtual sequence
function aes_vseq::new(string name = "aes_vseq");
	super.new(name);
endfunction

// body: Drives data to the ct and kt sequencers.
task aes_vseq::body();
	repeat (burst_count) begin
		randcase
			90: begin
				aes_burst_vseq#(CT_ITEM, KT_ITEM) burst_vseq;
				burst_vseq = aes_burst_vseq#(CT_ITEM, KT_ITEM)::type_id::create("burst_vseq");
				if (!burst_vseq.randomize()) begin
					`uvm_fatal("AES_BURST_VSEQ", "Randomization failed for burst_vseq")
				end
				burst_vseq.start(p_sequencer, this);
			end
			10: begin
				aes_simul_vseq#(CT_ITEM, KT_ITEM) simul_vseq;
				simul_vseq = aes_simul_vseq#(CT_ITEM, KT_ITEM)::type_id::create("simul_vseq");
				simul_vseq.start(p_sequencer, this);
			end
		endcase
	end
endtask
