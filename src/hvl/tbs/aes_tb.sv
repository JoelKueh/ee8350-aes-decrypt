// aes_tb.sv
//
// Top-level testbench for the AES decryption core. Instantiates the DUT,
// binds the various interfaces, places virtual interfaces in the config db,
// and runs the test.
//

`include "uvm_macros.svh"

module aes_tb ();

	import uvm_pkg::*;
	import aes_env_pkg::*;

    // Clock and Reset Instantiation
	logic clk_drv;
    wire clk;
    wire rst;

    // Interface Instantiation
    rv_if#(   128) m_ct (.*);
    rv_if#(KEYLEN) m_kt (.*);
    rv_if#(   128) m_pt (.*);
    ksch_buffer_if#(KSCH_BUFFER_DEPTH) m_ksch_buffer (.*);
	sync_reset_bfm m_rst (.*);

    // Parameterizable DUT instantiation
    aes_adapter#(KEYLEN) dut_adapter (.*);

	// Drive the clock signal
	assign clk = clk_drv;
	initial begin
		clk_drv = '0;
		forever #5 clk_drv = ~clk_drv;
	end

	// Place the virtual interfaces in the configdb and run the test
	initial begin
		uvm_config_db#(virtual sync_reset_bfm)::set(null, "*", "rst_bfm", m_rst);
		uvm_config_db#(txt_rv_vif_t)::set(null, "*", "ct_vif", m_ct);
		uvm_config_db#(key_rv_vif_t)::set(null, "*", "kt_vif", m_kt);
		uvm_config_db#(txt_rv_vif_t)::set(null, "*", "pt_vif", m_pt);
		run_test();
	end

endmodule
