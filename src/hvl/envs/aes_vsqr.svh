// aes_vsqr.sv
//
// Top-level virtual sequencer for verifying the AES core. Contains text streams for
// the CT and KT interfaces.
//

class aes_vsqr extends uvm_sequencer;
	`uvm_component_utils(aes_vsqr);

	uvm_sequencer#(ct_t) ct_sqr;
	uvm_sequencer#(kt_t) kt_sqr;

	function new(string name="aes_vsqr", uvm_component parent);
		super.new(name, parent);
	endfunction
endclass
