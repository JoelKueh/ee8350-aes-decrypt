// aes_rv_drv.svh
//
// Ready/valid interface driver for driving ct and kt interfaces.
//

class aes_rv_drv#(type REQ, type VIF) extends uvm_driver#(REQ);
	`uvm_component_param_utils(aes_rv_drv#(REQ, VIF))

	VIF rv_vif;
	bit in_flight;
	bit is_mstr;

	extern function new(string name, uvm_component parent);
	extern virtual function void build_phase(uvm_phase phase);
	extern virtual task run_phase(uvm_phase phase);

	extern virtual task run_mstr();
	extern virtual task run_slv();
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
	uvm_config_db#(bit)::get(this, "", "is_mstr", is_mstr);
endfunction

// run_phase: Drive text on the ready/valid interface.
task aes_rv_drv::run_phase(uvm_phase phase);
	if (is_mstr) begin
		run_mstr();
	end else begin
		run_slv();
	end
endtask

// run_mstr: Run the driver (drive requests in a forever loop).
task aes_rv_drv::run_mstr();
	REQ req;

	forever begin
		rv_vif.wait_for_reset(0);

		fork
			forever begin
				seq_item_port.get_next_item(req);
				in_flight = 1'b1;
				rv_vif.wait_delay(req.delay);
				rv_vif.drive_data(req.data);
				seq_item_port.item_done();
				in_flight = 1'b0;
			end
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

// run_slv: Run the driver (drive requests in a forever loop).
task aes_rv_drv::run_slv();
	forever begin
		rv_vif.wait_for_reset(0);

		fork
			forever rv_vif.drive_ready(1'b1);
			rv_vif.wait_for_reset(1);
		join_any
		disable fork;

		rv_vif.reset_slv_signals();
	end
endtask
