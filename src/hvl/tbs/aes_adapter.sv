// aes_adapter.sv
//
// Adapter for the AES core. Bridges the interfaces used by the agents to the
// wire definitions used by the DUT.
//

`include "uvm_macros.svh"

module aes_adapter import aes_env_pkg::*; (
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
			bind dut.KschBuffer_u aes_ksch_buffer_sva ksch_buffer_sva (
                .kt_vld        (aes_tb.dut_adapter.dut_128.dut.KeyExpand128_u.kt_vld),
                .kt_rdy        (aes_tb.dut_adapter.dut_128.dut.KeyExpand128_u.kt_rdy),
                .*
            );
            bind dut.KeyExpand128_u aes_keyexp_sva keyexp_sva (
                .rcon (Rcon),
                .*
            );
			bind dut aes_sva top_sva (
                .decrypt_state (decrypt_u.decrypt_state),
                .decrypt_last  (decrypt_u.last_round),
	            .keyexp_state  (KeyExpand128_u.keyexp_state),
                .rkey_vld      (decrypt_u.rkey_vld),
                .*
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
			bind dut.KschBuffer_u aes_ksch_buffer_sva ksch_buffer_sva (
                .kt_vld        (aes_tb.dut_adapter.dut_192.dut.KeyExpand192_u.kt_vld),
                .kt_rdy        (aes_tb.dut_adapter.dut_192.dut.KeyExpand192_u.kt_rdy),
                .*
            );
            bind dut.KeyExpand192_u aes_keyexp_sva keyexp_sva (
                .rcon (Rcon),
                .*
            );
			bind dut aes_sva top_sva (
                .decrypt_state (decrypt_u.decrypt_state),
                .decrypt_last  (decrypt_u.last_round),
	            .keyexp_state  (KeyExpand192_u.keyexp_state),
                .rkey_vld      (decrypt_u.rkey_vld),
                .*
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
			bind dut.KschBuffer_u aes_ksch_buffer_sva ksch_buffer_sva (
                .kt_vld        (aes_tb.dut_adapter.dut_256.dut.KeyExpand256_u.kt_vld),
                .kt_rdy        (aes_tb.dut_adapter.dut_256.dut.KeyExpand256_u.kt_rdy),
                .*
            );
            bind dut.KeyExpand256_u aes_keyexp_sva keyexp_sva (
                .rcon (Rcon),
                .*
            );
			bind dut aes_sva top_sva (
                .decrypt_state (decrypt_u.decrypt_state),
                .decrypt_last  (decrypt_u.last_round),
	            .keyexp_state  (KeyExpand256_u.keyexp_state),
                .rkey_vld      (decrypt_u.rkey_vld),
                .*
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
