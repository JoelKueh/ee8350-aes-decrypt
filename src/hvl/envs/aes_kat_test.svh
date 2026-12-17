// aes_kat_test.svh
//
// Known answer test for the AES core tets.
//
// Verified against the plaintext from the dataset transitively:
// - DUT is checked against the golden model as normal
// - Golden model is verified against the entire KAT dataset
//

class aes_kat_test extends aes_base_test;
	`uvm_component_utils(aes_kat_test)

	extern function new(string name = "aes_kat_test", uvm_component parent = null);
	extern virtual task main_phase(uvm_phase phase);
endclass

function aes_kat_test::new(string name = "aes_kat_test", uvm_component parent = null);
	super.new(name, parent);
endfunction

task aes_kat_test::main_phase(uvm_phase phase);
	aes_kat_vseq vseq;

	phase.raise_objection(this);
	super.main_phase(phase);

	vseq = aes_kat_vseq::type_id::create("vseq");
	vseq.start(env.vsqr);
	env.sb.wait_for_done();

	phase.drop_objection(this);
endtask
