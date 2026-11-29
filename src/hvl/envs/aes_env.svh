// aes_env.sv
//
// Top-level environment for verifying the AES core. Drives text on the CT and KT
// ready/valid interfaces and observes text on the PT interface.
//

class aes_env extends uvm_env;
    `uvm_component_utils(aes_env)

	txt_rv_vif_t ct_vif;
	key_rv_vif_t kt_vif;
	txt_rv_vif_t pt_vif;

	aes_rv_agent#(txt_item_t, txt_rv_vif_t) ct_agent;
	aes_rv_agent#(key_item_t, key_rv_vif_t) kt_agent;
	aes_rv_agent#(txt_item_t, txt_rv_vif_t) pt_agent;

	aes_vsqr#(txt_item_t, key_item_t) vsqr;
	aes_sb sb;

	extern function new(string name, uvm_component parent);
	extern virtual function void build_phase(uvm_phase phase);
	extern virtual function void connect_phase(uvm_phase phase);
endclass

// Constructor: Creates a new aes_env.
function aes_env::new(string name, uvm_component parent);
	super.new(name, parent);
endfunction

// build_phase: Instantiates the agents, vseq, and scoreboard.
function void aes_env::build_phase(uvm_phase phase);
	super.build_phase(phase);

	// Instantiate the agnets
	ct_agent = aes_rv_agent#(txt_item_t, txt_rv_vif_t)::type_id::create("ct_agent", this);
	kt_agent = aes_rv_agent#(key_item_t, key_rv_vif_t)::type_id::create("kt_agent", this);
	pt_agent = aes_rv_agent#(txt_item_t, txt_rv_vif_t)::type_id::create("pt_agent", this);

	// Instantiate the virtual sequencer and scoreboard
	vsqr = aes_vsqr#(txt_item_t, key_item_t)::type_id::create("aes_vsqr", this);
	sb = aes_sb::type_id::create("aes_sb", this);

	// Read the virtual interfaces from the config database
	if (!uvm_config_db#(txt_rv_vif_t)::get(this, "", "ct_vif", ct_vif)) begin
		`uvm_fatal("AES_ENV", "uvm_config_db::get failed for ct_vif")
	end

	if (!uvm_config_db#(key_rv_vif_t)::get(this, "", "kt_vif", kt_vif)) begin
		`uvm_fatal("AES_ENV", "uvm_config_db::get failed for kt_vif")
	end

	if (!uvm_config_db#(txt_rv_vif_t)::get(this, "", "pt_vif", pt_vif)) begin
		`uvm_fatal("AES_ENV", "uvm_config_db::get failed for pt_vif")
	end

	// Forward the virtual interfaces to the agents in the environment
	uvm_config_db#(txt_rv_vif_t)::set(this, "ct_agent.*", "rv_vif", ct_vif);
	uvm_config_db#(key_rv_vif_t)::set(this, "kt_agent.*", "rv_vif", kt_vif);
	uvm_config_db#(txt_rv_vif_t)::set(this, "pt_agent.*", "rv_vif", pt_vif);
endfunction

// connect_phase: Connects the scoreboard and virtual sequencer
function void aes_env::connect_phase(uvm_phase phase);
	super.connect_phase(phase);

	// Connect the monitors to the scoreboard
	ct_agent.mon.mon_ap.connect(sb.ct_ap);
	kt_agent.mon.mon_ap.connect(sb.kt_ap);
	pt_agent.mon.mon_ap.connect(sb.pt_ap);

	// Connect the virtual sequencer to the agent sequencers
	vsqr.ct_sqr = ct_agent.sqr;
	vsqr.kt_sqr = kt_agent.sqr;
endfunction
