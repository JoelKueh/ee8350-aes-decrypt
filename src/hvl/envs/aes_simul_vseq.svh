// aes_simul_vseq.svh
//
// Sequence that attempts simultaneous ct_vld/kt_vld handshake to catch overwrite bugs.
// DUT should allow kt_hs, then allow ct_hs after KeyExpand has finished computing.
//

class aes_simul_vseq #(
	type CT_ITEM = txt_item_t,
	type KT_ITEM = key_item_t
) extends uvm_sequence;
	`uvm_declare_p_sequencer(aes_vsqr#(CT_ITEM, KT_ITEM))
	`uvm_object_param_utils(aes_simul_vseq#(CT_ITEM, KT_ITEM))

	extern function new(string name = "aes_simul_vseq");
	extern task body();
endclass

// Constructor: Creates a new virtual sequence
function aes_simul_vseq::new(string name = "aes_simul_vseq");
	super.new(name);
endfunction

// body: Drives data to the ct and kt sequencers.
task aes_simul_vseq::body();
	// Instantiate the ciphertext and keytext sequences.
	aes_rv_seq#(CT_ITEM) ct_seq = aes_rv_seq#(CT_ITEM)::type_id::create("ct_seq");
	aes_rv_seq#(KT_ITEM) kt_seq = aes_rv_seq#(KT_ITEM)::type_id::create("kt_seq");

	// Create the items for the sequences.
	ct_seq.random   = 1'b0;
	ct_seq.items    = new[1];
	ct_seq.items[0] = CT_ITEM::type_id::create("ct_item");
	if (!ct_seq.items[0].randomize() with {
		delay == 0;
	}) begin
		`uvm_fatal("AES_SIMUL_VSEQ", "Randomization failed for ct item in aes_simul_vseq")
	end

	kt_seq.random   = 1'b0;
	kt_seq.items    = new[1];
	kt_seq.items[0] = KT_ITEM::type_id::create("kt_item");
	if (!kt_seq.items[0].randomize() with {
		delay == 0;
	}) begin
		`uvm_fatal("AES_SIMUL_VSEQ", "Randomization failed for kt item in aes_simul_vseq")
	end

	// Start the sequences on the sequencers.
	fork
		ct_seq.start(p_sequencer.ct_sqr, this);
		kt_seq.start(p_sequencer.kt_sqr, this);
	join
endtask
