// aes_rv_item.sv
//
// Ready/valid text item.
// Stores data in reversed order as [0:WIDTH-1] to match FIPS-197.
//

class aes_rv_item#(parameter int DATA_W) extends uvm_sequence_item;
	rand bit [0:DATA_W-1] data;

	`uvm_object_param_utils_begin(aes_rv_item#(DATA_W))
		`uvm_field_int(data, UVM_DEFAULT)
	`uvm_object_utils_end

	function new(string name = "aes_rv_item");
		super.new(name);
	endfunction
endclass
