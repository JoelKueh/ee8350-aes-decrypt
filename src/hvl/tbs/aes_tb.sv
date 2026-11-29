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
    wire clk;
    wire rst;

    // Interface Instantiation
    rv_if#(KEYLEN) m_kt (.*);
    rv_if#(128) m_ct (.*);
    rv_if#(128) m_pt (.*);
    ksch_buffer_if#(KSCH_BUFFER_DEPTH) m_ksch_buffer (.*);

    // Parameterizable DUT instantiation
    aes_adapter#(KEYLEN) dut_adapter (.*);

    // TODO: Run the test and configure the environment through the config db.

endmodule
