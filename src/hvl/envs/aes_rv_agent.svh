// aes_agent.sv
//
// Ready/valid agent for the aes_core.
//

class aes_rv_agent#(type REQ) extends uvm_agent;
	`uvm_component_param_utils(aes_rv_agent#(REQ))

	aes_rv_drv#(REQ) drv;
	aes_rv_mon#(REQ) mon;
	uvm_sequencer#(REQ) sqr;

	extern function aes_rv_agent::new(string name, uvm_component parent);
	extern function void aes_rv_agent::build_pahse(uvm_phase phase);
	extern function void aes_rv_agent::connect_phase(uvm_phase phase);
endclass

// Constructor: Instantiates a new agent
function aes_rv_agent::new(string name, uvm_component parent);
	super.new(name, parent);
endfunction

// build_phase: Instantiate the components of the agent
function void aes_rv_agent::build_pahse(uvm_phase phase);
	drv = aes_rv_drv#(REQ)::type_id::create("drv");
	mon = aes_rv_mon#(REQ)::type_id::create("req");
	sqr = uvm_sequencer#(REQ)::type_id::create("sqr");
endfunction

// connect_phase: Connect the driver to the sequencer
function void aes_rv_agent::connect_phase(uvm_phase phase);
	drv.seq_item_port.connect(sqr.seq_item_export);
endfunction
