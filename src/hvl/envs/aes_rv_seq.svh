// aes_rv_seq.sv
//
// Ready/valid text sequence.
//

class aes_rv_seq#(type REQ) extends uvm_sequence#(REQ);
    `uvm_object_param_utils(aes_rv_seq#(REQ))

	REQ items[];
	int fixed_delay;
	bit random;

    extern function new(string name = "aes_rv_seq");
	extern virtual task body();
endclass

// Constructor: Creates a new sequence
function aes_rv_seq::new(string name = "aes_rv_seq");
	super.new(name);
	random = 1'b1;
	fixed_delay = -1;
endfunction

// body: Randomizes rv items and sends them to the sequencer.
task aes_rv_seq::body();
	for (int i = 0; i < items.size(); i++) begin
		if (random) begin
			items[i] = REQ::type_id::create($sformatf("item_%0d", i));
			if (!items[i].randomize() with {
				if (local::fixed_delay >= 0) delay == local::fixed_delay;
			}) begin
				`uvm_fatal("AES_RV_SEQ", "Randomization failed for item in aes_rv_seq")
			end
		end
		start_item(items[i]);
		finish_item(items[i]);
	end
endtask
