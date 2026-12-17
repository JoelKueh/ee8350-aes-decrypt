// aes_rv_item.svh
//
// Ready/valid text item.
// Stores data in reversed order as [0:WIDTH-1] to match FIPS-197.
//

class aes_rv_item#(parameter int DATA_W) extends uvm_sequence_item;
	rand bit [0:DATA_W-1] data;
	rand int unsigned     delay;

	`uvm_object_param_utils_begin(aes_rv_item#(DATA_W))
		`uvm_field_int(data, UVM_DEFAULT)
		`uvm_field_int(delay, UVM_DEFAULT)
	`uvm_object_utils_end

	constraint c_delay {
		soft delay inside {[0:20]};
	}

	function new(string name = "aes_rv_item");
		super.new(name);
	endfunction
endclass
