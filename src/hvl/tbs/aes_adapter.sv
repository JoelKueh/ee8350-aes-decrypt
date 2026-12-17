// aes_adapter.sv
//
// Adapter for the AES core. Bridges the interfaces used by the agents to the
// wire definitions used by the DUT.
//

`include "uvm_macros.svh"

module aes_adapter#(
    parameter int KEYLEN
) (
    input logic clk,
    input logic rst,
    rv_if.slv m_kt,
    rv_if.slv m_ct,
    rv_if.mstr m_pt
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
        if (KEYLEN == 128) begin : dut_128
            aes_decrypt128 dut (.*);

			bind dut.decrypt_u aes_decrypt_sva decrypt_sva (.*);
			bind dut.KschBuffer_u aes_ksch_buffer_sva ksch_buffer_sva (.*);
			bind dut aes_keyexp_sva keyexp_sva (
				.clk          (KeyExpand128_u.clk),
				.rst          (KeyExpand128_u.rst),
				.decrypt_idle (decrypt_u.decrypt_state[0] == 1),
				.keyexp_state (KeyExpand128_u.keyexp_state),
				.rcon         (KeyExpand128_u.Rcon),
				.rkey_vld     (KeyExpand128_u.rkey_vld),
				.kt_vld       (KeyExpand128_u.kt_vld),
				.kt_rdy       (KeyExpand128_u.kt_rdy)
			);

			bind InvSbox aes_sbox_cov invsbox_cov (
				.clk (aes_tb.dut_adapter.clk),
				.rst (aes_tb.dut_adapter.rst),
				.en  (!(aes_tb.dut_adapter.dut_128.dut.decrypt_u.decrypt_state == 15'b1)),
				.b   (d)
			);
			bind Sbox aes_sbox_cov sbox_cov (
				.clk (aes_tb.dut_adapter.clk),
				.rst (aes_tb.dut_adapter.rst),
				.en  (aes_tb.dut_adapter.dut_128.dut.KeyExpand128_u.rkey_vld),
				.b   (d)
			);
			bind dut aes_cov cov (.*);
        end else if (KEYLEN == 192) begin : dut_192
            aes_decrypt192 dut (.*);

			bind dut.decrypt_u aes_decrypt_sva decrypt_sva (.*);
			bind dut.KschBuffer_u aes_ksch_buffer_sva ksch_buffer_sva (.*);
			bind dut aes_keyexp_sva keyexp_sva (
				.clk          (KeyExpand192_u.clk),
				.rst          (KeyExpand192_u.rst),
				.decrypt_idle (decrypt_u.decrypt_state[0] == 1),
				.keyexp_state (KeyExpand192_u.keyexp_state),
				.rcon         (KeyExpand192_u.Rcon),
				.rkey_vld     (KeyExpand192_u.rkey_vld),
				.kt_vld       (KeyExpand192_u.kt_vld),
				.kt_rdy       (KeyExpand192_u.kt_rdy)
			);

			bind InvSbox aes_sbox_cov invsbox_cov (
				.clk (aes_tb.dut_adapter.clk),
				.rst (aes_tb.dut_adapter.rst),
				.en  (!(aes_tb.dut_adapter.dut_192.dut.decrypt_u.decrypt_state == 15'b1)),
				.b   (d)
			);
			bind Sbox aes_sbox_cov sbox_cov (
				.clk (aes_tb.dut_adapter.clk),
				.rst (aes_tb.dut_adapter.rst),
				.en  (aes_tb.dut_adapter.dut_192.dut.KeyExpand192_u.rkey_vld),
				.b   (d)
			);
			bind dut aes_cov cov (.*);
        end else if (KEYLEN == 256) begin : dut_256
            aes_decrypt256 dut (.*);

			bind dut.decrypt_u aes_decrypt_sva decrypt_sva (.*);
			bind dut.KschBuffer_u aes_ksch_buffer_sva ksch_buffer_sva (.*);
			bind dut aes_keyexp_sva keyexp_sva (
				.clk          (KeyExpand256_u.clk),
				.rst          (KeyExpand256_u.rst),
				.decrypt_idle (decrypt_u.decrypt_state[0] == 1),
				.keyexp_state (KeyExpand256_u.keyexp_state),
				.rcon         (KeyExpand256_u.Rcon),
				.rkey_vld     (KeyExpand256_u.rkey_vld),
				.kt_vld       (KeyExpand256_u.kt_vld),
				.kt_rdy       (KeyExpand256_u.kt_rdy)
			);

			bind InvSbox aes_sbox_cov invsbox_cov (
				.clk (aes_tb.dut_adapter.clk),
				.rst (aes_tb.dut_adapter.rst),
				.en  (!(aes_tb.dut_adapter.dut_256.dut.decrypt_u.decrypt_state == 15'b1)),
				.b   (d)
			);
			bind Sbox aes_sbox_cov sbox_cov (
				.clk (aes_tb.dut_adapter.clk),
				.rst (aes_tb.dut_adapter.rst),
				.en  (aes_tb.dut_adapter.dut_256.dut.KeyExpand256_u.rkey_vld),
				.b   (d)
			);
			bind dut aes_cov cov (.*);
        end else begin : dut_invalid
            initial begin
                `uvm_fatal("CONFIGURATION", $sformatf("Invalid keylength: KEYLEN=%d", KEYLEN))
            end
        end
    endgenerate

endmodule
