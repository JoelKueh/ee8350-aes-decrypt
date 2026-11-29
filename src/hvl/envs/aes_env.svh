// aes_env.sv
//
// Top-level environment for verifying the AES core. Drives text on the CT and KT
// ready/valid interfaces and observes text on the PT interface.
//

class aes_env extends uvm_env;
    `uvm_object_utils(aes_env)

	aes_rv_agent#(aes_rv_item#(   128)) ct_agent;
	aes_rv_agent#(aes_rv_item#(KEYLEN)) kt_agent;
	aes_rv_agent#(aes_rv_item#(   128)) pt_agent;

	aes_vsqr vsqr;
	aes_sb sb;

	extern function new(string name, uvm_component parent);
	extern virtual function void build_phase(uvm_phase phase);
	extern virtual function void connect_phase(uvm_phase phase);
endclass

// Constructor: Creates a new afm_env.
function aes_env::new(string name, uvm_component parent);
	super.new(name, parent);
endfunction

// build_phase: Instantiates the agents, vseq, and scoreboard.
function void aes_env::build_phase(phase);
	super.build_phase(phase);

	ct_agent = aes_rv_agent#(aes_rv_item#(   128))::type_id::create("ct_agent", this);
	kt_agent = aes_rv_agent#(aes_rv_item#(KEYLEN))::type_id::create("kt_agent", this);
	pt_agent = aes_rv_agent#(aes_rv_item#(   128))::type_id::create("pt_agent", this);

	vsqr = aes_vsqr::type_id::create("aes_vsqr", this);
	sb = aes_sb::type_id::create("aes_sb", this);
endfunction

// connect_phase: Connects the scoreboard and virtual sequencer
function void aes_env::connect_phase(phase);
	super.connect_phase(phase);

	ct_agent.mon.mon_ap.connect(sb.ct_ap);
	kt_agent.mon.mon_ap.connect(sb.kt_ap);
	pt_agent.mon.mon_ap.connect(sb.pt_ap);

	vsqr.ct_sqr = ct_agent.sqr;
	vsqr.kt_sqr = kt_agent.sqr;
endfunction
