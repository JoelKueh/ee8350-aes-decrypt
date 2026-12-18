// aes_fpv_top.sv
//
// FPV top module for the AES core
//

module aes_fpv_top import aes_env_pkg::*; (
    input  logic              clk,
    input  logic              rst,

    input  logic [0:KEYLEN-1] kt,
    input  logic              kt_vld,
    output logic              kt_rdy,

    input  logic [0:127]      ct,
    input  logic              ct_vld,
    output logic              ct_rdy,

    output logic [0:127]      pt,
    output logic              pt_vld
);

    // Instantiate the DUT and bind the SVA modules.
    // It's as simple as that folks!
    // I really wish that DPV were this easy :)
    generate
        if (KEYLEN == 128) begin : dut_128
            aes_decrypt128 dut (.*);

            bind dut.decrypt_u aes_decrypt_sva decrypt_sva (.*);
            bind dut.KschBuffer_u aes_ksch_buffer_sva ksch_buffer_sva (
                .kt_vld (aes_fpv_top.kt_vld),
                .kt_rdy (aes_fpv_top.kt_rdy),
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
        end else if (KEYLEN == 192) begin : dut_192
            aes_decrypt192 dut (.*);

            bind dut.decrypt_u aes_decrypt_sva decrypt_sva (.*);
            bind dut.KschBuffer_u aes_ksch_buffer_sva ksch_buffer_sva (
                .kt_vld (aes_fpv_top.kt_vld),
                .kt_rdy (aes_fpv_top.kt_rdy),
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
        end else if (KEYLEN == 256) begin : dut_256
            aes_decrypt256 dut (.*);

            bind dut.decrypt_u aes_decrypt_sva decrypt_sva (.*);
            bind dut.KschBuffer_u aes_ksch_buffer_sva ksch_buffer_sva (
                .kt_vld (aes_fpv_top.kt_vld),
                .kt_rdy (aes_fpv_top.kt_rdy),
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
        end
    endgenerate

endmodule
