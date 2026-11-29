// aes_vsqr.sv
//
// Top-level virtual sequencer for verifying the AES core. Contains text streams for
// the CT and KT interfaces.
//

class aes_vsqr#(type CT_ITEM, type KT_ITEM) extends uvm_sequencer;
	`uvm_component_param_utils(aes_vsqr#(CT_ITEM, KT_ITEM));

	uvm_sequencer#(CT_ITEM) ct_sqr;
	uvm_sequencer#(KT_ITEM) kt_sqr;

	function new(string name="aes_vsqr", uvm_component parent);
		super.new(name, parent);
	endfunction
endclass
