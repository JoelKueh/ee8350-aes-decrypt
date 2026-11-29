// aes_adapter.sv
//
// Adapter for the AES core. Bridges the interfaces used by the agents to the
// wire definitions used by the DUT.
//

`include "uvm_macros.svh"

module aes_adapter#(
    parameter int KEYLEN
) (
    input wire clk,
    input wire rst,
    rv_if.slv m_kt,
    rv_if.slv m_ct,
    rv_if.mstr m_pt,
    ksch_buffer_if.dut m_ksch_buffer
);

	import uvm_pkg::*;

    // Glue wire instantiation
    wire [0:KEYLEN-1] kt;
    wire              kt_vld;
    wire              kt_rdy;
    
    wire [0:127] ct;
    wire         ct_vld;
    wire         ct_rdy;
    
    wire [0:127] pt;
    wire         pt_vld;
	logic        pt_vld_q;

    // Interface assignment
	assign kt     = m_kt.data;
	assign kt_vld = m_kt.valid;
	assign m_kt.ready = kt_rdy;

	assign ct     = m_ct.data;
	assign ct_vld = m_ct.valid;
	assign m_ct.ready = ct_rdy;

	// Fix the valid port to be single-pulse
	always_ff @(posedge clk) begin
		if (rst) pt_vld_q <= 1'b0;
		else     pt_vld_q <= pt_vld;
	end

	assign m_pt.data  = pt;
	assign m_pt.valid = pt_vld & ~pt_vld_q;

    // Parameterizable DUT instantiation
    generate
        if (KEYLEN == 128) begin : decrypt128
            aes_decrypt128 dut (.*);
        end else if (KEYLEN == 192) begin : decrypt192
            aes_decrypt192 dut (.*);
        end else if (KEYLEN == 256) begin : decrypt256
            aes_decrypt256 dut (.*);
        end else begin : decryptInvalid
            initial begin
                `uvm_fatal("CONFIGURATION", $sformatf("Invalid keylength: KEYLEN=%d", KEYLEN))
            end
        end
    endgenerate

endmodule
