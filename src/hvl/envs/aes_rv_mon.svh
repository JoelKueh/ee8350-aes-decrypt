// aes_rv_mon.svh
//
// Ready/valid interface monitor for ct and kt interfaces.
//

class aes_rv_mon#(type REQ, type VIF) extends uvm_monitor;
	`uvm_component_param_utils(aes_rv_mon#(REQ, VIF))

	VIF rv_vif;

	uvm_analysis_port#(REQ) mon_ap;

	extern function new(string name, uvm_component parent);
	extern virtual function void build_phase(uvm_phase phase);
	extern virtual task run_phase(uvm_phase phase);
	extern virtual task run_monitor();
endclass

// Constructor: Instantiate a new driver
function aes_rv_mon::new(string name, uvm_component parent);
	super.new(name, parent);
endfunction

// run_phase: Build phase, read the vif from the configdb
function void aes_rv_mon::build_phase(uvm_phase phase);
	super.build_phase(phase);

	mon_ap = new("mon_ap", this);

	if (!uvm_config_db#(VIF)::get(this, "", "rv_vif", rv_vif)) begin
		`uvm_fatal("AES_RV_DRV", "uvm_config_db::get failed for rv_vif")
	end
endfunction

// run_phase: Drive text on the ready/valid interface.
task aes_rv_mon::run_phase(uvm_phase phase);
	REQ req;
	req = REQ::type_id::create("req");

	forever begin
		rv_vif.wait_for_reset(0);

		fork
			run_monitor();
			rv_vif.wait_for_reset(1);
		join_any
		disable fork;
	end
endtask

task aes_rv_mon::run_monitor();
	forever begin
		rv_vif.get_data(req.data);
		mon_ap.write(req);
	end
endtask
