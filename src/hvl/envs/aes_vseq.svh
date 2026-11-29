// aes_vseq.sv
//
// Top-level virtual sequence for verifying the AES core. Contains text streams for
// the PT and CT interfaces.
//

class aes_vseq#(
	type CT = ct_t,
	type KT = kt_t
) extends uvm_sequence;
	rand int ct_count;
	rand int kt_count;

	`uvm_declare_p_sequencer(aes_vsqr#(CT, KT))

	`uvm_object_param_utils_begin(aes_vseq#(CT, KT))
		`uvm_field_int(ct_count, UVM_DEFAULT)
		`uvm_field_int(kt_count, UVM_DEFAULT)
	`uvm_object_utils_end

	extern function new(string name = "aes_vseq");
	extern task body();
endclass

// Constructor: Creates a new virtual sequence
function aes_vseq::new(string name = "aes_vseq");
	super.new(name);
endfunction

// Constructor: Drives data to the ct and kt sequencers.
task aes_vseq::body();
	fork
		begin
			aes_rv_seq#(CT) ct_seq = aes_rv_seq#(CT)::type_id::create("ct_seq");
			ct_seq.items = new[ct_count];
			ct_seq.set_sequencer(p_sequencer.ct_sqr);
			if (!std::randomize(ct_seq)) begin
				`uvm_fatal("AES_VSEQ", "Randomization failed for ct_seq")
			end
			ct_seq.start(p_sequencer.ct_sqr);
		end

		begin
			aes_rv_seq#(KT) kt_seq = aes_rv_seq#(KT)::type_id::create("kt_seq");
			kt_seq.items = new[kt_count];
			kt_seq.set_sequencer(p_sequencer.kt_sqr);
			if (!std::randomize(kt_seq)) begin
				`uvm_fatal("AES_VSEQ", "Randomization failed for kt_seq")
			end
			kt_seq.start(p_sequencer.kt_sqr);
		end
	join
endtask
