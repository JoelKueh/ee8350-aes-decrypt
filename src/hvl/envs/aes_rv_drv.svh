// aes_rv_drv.svh
//
// Ready/valid interface driver for driving ct and kt interfaces.
//

class aes_rv_drv#(type REQ) extends uvm_driver#(REQ);
	`uvm_component_param_utils(aes_rv_drv#(REQ))

	virtual rv_if rv_vif;

	extern function new(string name, uvm_component parent);
	extern task build_phase(uvm_phase phase);
	extern task run_phase(uvm_phase phase);
endclass

// Constructor: Instantiate a new driver
function aes_rv_drv::new(string name, uvm_component parent);
	super.new(name, parent);
endfunction

// build_phase: Read the vif from the configdb
task aes_rv_drv::build_phase(uvm_phase phase);
	super.build_phase(phase);

	if (!uvm_config_db#(virtual rv_if)::get(this, "", "rv_vif", rv_vif)) begin
		`uvm_fatal("AES_RV_DRV", "uvm_config_db::get failed for rv_vif")
	end
endtask

// run_phase: Drive text on the ready/valid interface.
task aes_rv_drv::run_phase(uvm_phase phase);
	REQ req;

	forever begin
		seq_item_port.get_next_item(req);
		// TODO: Insert delay between CT/PT sending.
		rv_vif.drive_data(req);
		seq_item_port.item_done();
	end
endtask
