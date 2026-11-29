// aes_sb.sv
//
// Top-level scoreboard for verifying the AES core. Verifies ovserved CT, KT, and PT
// against a MATLAB model using DPI-C.
//

class aes_sb extends uvm_component;
	`uvm_component_utils(aes_sb)

	`uvm_analysis_imp_decl(_ct)
	`uvm_analysis_imp_decl(_kt)
	`uvm_analysis_imp_decl(_pt)

	uvm_analysis_imp_ct#(aes_rv_item#(   128), aes_sb) ct_ap;
	uvm_analysis_imp_kt#(aes_rv_item#(KEYLEN), aes_sb) kt_ap;
	uvm_analysis_imp_pt#(aes_rv_item#(   128), aes_sb) pt_ap;

	extern function new(string name, uvm_component parent);
	extern function build_phase(uvm_phase phase);
	extern function uvm_phase(uvm_phase phase);
endclass

// Constructor: Creates a new instance of the aes_scoreboard
function aes_sb::new(string name, uvm_component parent);
	super.new(name, parent);
endfunction

// build_phase: Instantiates the analysis ports
function aes_sb::build_phase(uvm_phase phase);
	super.build_phase(phase);
endfunction

// check_phase: Verifies that there are no unmatched KT or CT.
function aes_sb::check_phase(uvm_phase phase);
	super.check_phase(phase);
endfunction
