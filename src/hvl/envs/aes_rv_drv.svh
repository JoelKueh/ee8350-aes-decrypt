// aes_rv_drv.svh
//
// Ready/valid interface driver for driving ct and kt interfaces.
// This only implements the mstr side of the rv driver. Does not implement slv side.
//

class aes_rv_drv#(type REQ, type VIF) extends uvm_driver#(REQ);
	`uvm_component_param_utils(aes_rv_drv#(REQ, VIF))

	VIF rv_vif;
	bit in_flight;

	extern function new(string name, uvm_component parent);
	extern virtual function void build_phase(uvm_phase phase);
	extern virtual task run_phase(uvm_phase phase);
	extern virtual task run_driver();
endclass

// Constructor: Instantiate a new driver
function aes_rv_drv::new(string name, uvm_component parent);
	super.new(name, parent);
endfunction

// build_phase: Read the vif from the configdb
function void aes_rv_drv::build_phase(uvm_phase phase);
	super.build_phase(phase);

	if (!uvm_config_db#(VIF)::get(this, "", "rv_vif", rv_vif)) begin
		`uvm_fatal("AES_RV_DRV", "uvm_config_db::get failed for rv_vif")
	end
endfunction

// run_phase: Drive text on the ready/valid interface.
task aes_rv_drv::run_phase(uvm_phase phase);
	REQ req;

	forever begin
		rv_vif.wait_for_reset(0);

		fork
			run_driver();
			rv_vif.wait_for_reset(1);
		join_any
		disable fork;

		if (in_flight) begin
			seq_item_port.item_done();
			in_flight = 1'b0;
		end
		rv_vif.reset_mstr_signals();
	end
endtask

// run_driver: Run the driver (drive requests in a forever loop).
task aes_rv_drv::run_driver();
	forever begin
		seq_item_port.get_next_item(req);
		in_flight = 1'b1;
		rv_vif.wait_delay(req.delay);
		rv_vif.drive_data(req.data);
		seq_item_port.item_done();
		in_flight = 1'b0;
	end
endtask
