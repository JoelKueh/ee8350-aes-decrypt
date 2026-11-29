// aes_agent.sv
//
// Ready/valid agent for the aes_core.
//

class aes_rv_agent#(type REQ, type VIF) extends uvm_agent;
	`uvm_component_param_utils(aes_rv_agent#(REQ, VIF))

	aes_rv_drv#(REQ, VIF) drv;
	aes_rv_mon#(REQ, VIF) mon;
	uvm_sequencer#(REQ) sqr;

	extern function new(string name, uvm_component parent);
	extern virtual function void build_pahse(uvm_phase phase);
	extern virtual function void connect_phase(uvm_phase phase);
endclass

// Constructor: Instantiates a new agent
function aes_rv_agent::new(string name, uvm_component parent);
	super.new(name, parent);
endfunction

// build_phase: Instantiate the components of the agent
function void aes_rv_agent::build_pahse(uvm_phase phase);
	drv = aes_rv_drv#(REQ, VIF)::type_id::create("drv", this);
	mon = aes_rv_mon#(REQ, VIF)::type_id::create("req", this);
	sqr = uvm_sequencer#(REQ)::type_id::create("sqr", this);
endfunction

// connect_phase: Connect the driver to the sequencer
function void aes_rv_agent::connect_phase(uvm_phase phase);
	drv.seq_item_port.connect(sqr.seq_item_export);
endfunction
