// aes_rv_seq.sv
//
// Ready/valid text sequence.
//

class aes_rv_seq#(type REQ) extends uvm_sequence#(REQ);
    `uvm_component_param_utils(aes_rv_seq#(REQ))

	REQ items[];

    extern function new(string name = "aes_rv_seq");
	extern virtual task body();
endclass

// Constructor: Creates a new sequence
function aes_rv_seq::new(string name = "aes_rv_seq");
	super.new(name);
endfunction

// body: Randomizes rv items and sends them to the sequencer.
task aes_rv_seq::body();
	for (int i = 0; i < items.size(); i++) begin
		items[i] = REQ::type_id::create($sformatf("item_%0d", i));

		if (!std::randomize(items[i])) begin
			`uvm_fatal("AES_RV_SEQ", "Randomization failed for item in aes_rv_seq")
		end

		start_item(items[i]);
		finish_item(items[i]);
	end
endtask
