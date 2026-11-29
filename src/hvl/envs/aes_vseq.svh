// aes_vseq.sv
//
// Top-level virtual sequence for verifying the AES core. Contains text streams for
// the PT and CT interfaces.
//

class aes_vseq#(
	type CT_ITEM = txt_item_t,
	type KT_ITEM = key_item_t
) extends uvm_sequence;
	rand int ct_count;
	rand int kt_count;

	CT_ITEM ct_items[];
	KT_ITEM kt_items[];
	bit random;

	`uvm_declare_p_sequencer(aes_vsqr#(CT_ITEM, KT_ITEM))

	`uvm_object_param_utils_begin(aes_vseq#(CT_ITEM, KT_ITEM))
		`uvm_field_int(ct_count, UVM_DEFAULT)
		`uvm_field_int(kt_count, UVM_DEFAULT)
	`uvm_object_utils_end

	extern function new(string name = "aes_vseq");
	extern task body();
endclass

// Constructor: Creates a new virtual sequence
function aes_vseq::new(string name = "aes_vseq");
	super.new(name);
	random = 1'b1;
endfunction

// Constructor: Drives data to the ct and kt sequencers.
task aes_vseq::body();
	fork
		begin
			aes_rv_seq#(CT_ITEM) ct_seq = aes_rv_seq#(CT_ITEM)::type_id::create("ct_seq");
			ct_seq.random = random;
			if (random) begin
				ct_seq.items = new[ct_count];
			end else begin
				ct_seq.items = ct_items;
			end
			ct_seq.set_sequencer(p_sequencer.ct_sqr);
			if (!ct_seq.randomize()) begin
				`uvm_fatal("AES_VSEQ", "Randomization failed for ct_seq")
			end
			ct_seq.start(p_sequencer.ct_sqr);
		end

		begin
			aes_rv_seq#(KT_ITEM) kt_seq = aes_rv_seq#(KT_ITEM)::type_id::create("kt_seq");
			kt_seq.random = random;
			if (random) begin
				kt_seq.items = new[kt_count];
			end else begin
				kt_seq.items = kt_items;
			end
			kt_seq.set_sequencer(p_sequencer.kt_sqr);
			if (!kt_seq.randomize()) begin
				`uvm_fatal("AES_VSEQ", "Randomization failed for kt_seq")
			end
			kt_seq.start(p_sequencer.kt_sqr);
		end
	join
endtask
