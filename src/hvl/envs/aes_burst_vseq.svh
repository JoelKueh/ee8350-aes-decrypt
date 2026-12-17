// aes_burst_vseq.svh
//
// Burst virtual sequence describing a series of back-to-back ciphertext decryptions.
//

class aes_burst_vseq #(
	type CT_ITEM = txt_item_t,
	type KT_ITEM = key_item_t
) extends uvm_sequence;
	rand int ct_count;

	CT_ITEM ct_items[];
	KT_ITEM kt_item;
	int fixed_delay;
	bit random;

	`uvm_declare_p_sequencer(aes_vsqr#(CT_ITEM, KT_ITEM))
	`uvm_object_param_utils_begin(aes_burst_vseq#(CT_ITEM, KT_ITEM))
		`uvm_field_int(ct_count, UVM_DEFAULT)
	`uvm_object_utils_end

	constraint c_ct_count {
		soft ct_count dist {
			0      :/ 30,
			[1:15] :/ 40,
			16     :/ 30
		};
	}

	extern function new(string name = "aes_burst_vseq");
	extern task body();
endclass

// Constructor: Creates a new virtual sequence
function aes_burst_vseq::new(string name = "aes_burst_vseq");
	super.new(name);
	random = 1'b1;
	fixed_delay = -1;
endfunction

// body: Drives data to the ct and kt sequencers.
task aes_burst_vseq::body();
	// Instantiate the ciphertext and keytext sequences.
	aes_rv_seq#(CT_ITEM) ct_seq = aes_rv_seq#(CT_ITEM)::type_id::create("ct_seq");
	aes_rv_seq#(KT_ITEM) kt_seq = aes_rv_seq#(KT_ITEM)::type_id::create("kt_seq");

	// Create the item array for the sequences.
	ct_seq.random = random;
	if (random) begin
		ct_seq.items = new[ct_count];
	end else begin
		ct_seq.items = ct_items;
	end

	kt_seq.random = random;
	if (random) begin
		kt_seq.items = new[1];
	end else begin
		kt_seq.items = '{kt_item};
	end

	ct_seq.fixed_delay = fixed_delay;
	kt_seq.fixed_delay = fixed_delay;

	// Start the sequences on the sequencers.
	kt_seq.start(p_sequencer.kt_sqr, this);
	if (ct_seq.items.size() > 0) begin
		ct_seq.start(p_sequencer.ct_sqr, this);
	end
endtask
