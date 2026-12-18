// aes_decrypt_sva.sv
//
// Assertions for the decrypt module of the AES core.
// Property references are to docs/properties.md (FPV, Decrypt section).
//

`include "aes_sva_macros.svh"

module aes_decrypt_sva (
    input wire         clk,
    input wire         rst,

    input wire         last_round,
    input wire [1:0]   klen_sel,
    input wire [14:0]  decrypt_state,
    input wire         next_rkey,
    input wire         ct_vld,
    input wire         ct_rdy,
    input wire         pt_vld
);

`ifndef FORMAL
    import uvm_pkg::*;
`endif
    import aes_pkg::*;

    wire s0    = decrypt_state == 15'b1;
    wire ct_hs = ct_vld && ct_rdy;

    // FPV_PD1 - `klen_sel` is consistent with `AES_MODE`
    property p_decrypt_klen_sel;
        @(posedge clk) sync_accept_on (rst)
        if (KEYLEN == 128)
            (klen_sel == 2'b00)
        else if (KEYLEN == 192)
            (klen_sel == 2'b01)
        else if (KEYLEN == 256)
            (klen_sel == 2'b10)
        else
            1'b0;
    endproperty
    a_p_decrypt_klen_sel: assert property (p_decrypt_klen_sel)
    else `AES_SVA_ERR("AES_DECRYPT_SVA", "klen_sel did not match AES_MODE")
    c_p_decrypt_klen_sel: cover property (p_decrypt_klen_sel);

    // FPV_PD2 - `decrypt_state` is S0 when coming out of reset
    property p_decrypt_reset_s0;
        @(posedge clk) rst |=> s0;
    endproperty
    a_p_decrypt_reset_s0: assert property (p_decrypt_reset_s0)
    else `AES_SVA_ERR("AES_DECRYPT_SVA", "Reset to S0 failed for Decrypt module")
    c_p_decrypt_reset_s0: cover property (p_decrypt_reset_s0);

    // FPV_PD3 - `decrypt_state` stays S0 until a handshake arrives on CT
    property p_decrypt_s0_idle;
        @(posedge clk) sync_accept_on (rst)
        (s0 && !ct_hs) |-> (!last_round ##1 s0);
    endproperty
    a_p_decrypt_s0_idle: assert property (p_decrypt_s0_idle)
    else `AES_SVA_ERR("AES_DECRYPT_SVA", "Decrypt moved out of S0 without a handshake on CT")
    c_p_decrypt_s0_idle: cover property (p_decrypt_s0_idle);

    // FPV_PD4 - `decrypt_state` is non-S0 during decryption and returns to S0 on completion
    property p_decrypt_s0_active;
        @(posedge clk) sync_accept_on (rst)
        ct_hs |=> (!s0)[*(LATENCY-1)] ##1 s0;
    endproperty
    a_p_decrypt_s0_active: assert property (p_decrypt_s0_active)
    else `AES_SVA_ERR("AES_DECRYPT_SVA", "Decrypt state sequence failed after handshake on CT")
    c_p_decrypt_s0_active: cover property (p_decrypt_s0_active);

    // FPV_PD5 - `next_rkey` is low iff `decrypt_state` is zero and there is no handshake on CT
    property p_decrypt_next_rkey_active;
        @(posedge clk) sync_accept_on (rst)
        (!s0 || ct_hs) == next_rkey;
    endproperty
    a_p_decrypt_next_rkey_active: assert property (p_decrypt_next_rkey_active)
    else `AES_SVA_ERR("AES_DECRYPT_SVA", "next_rkey was low when it should have been high")
    c_p_decrypt_next_rkey_active: cover property (p_decrypt_next_rkey_active);

    // SANITY - `decrypt_state` is one-hot encoded
    // - Not quite a sanity check, the other assertions need to know the one-hot encoding is valid
    // - This is an implementation detail of how we read state, not a fundamental property
    property p_decrypt_state_one_hot;
        @(posedge clk) sync_accept_on (rst)
        $onehot(decrypt_state);
    endproperty
    a_p_decrypt_state_one_hot: assert property (p_decrypt_state_one_hot)
    else `AES_SVA_ERR("AES_DECRYPT_SVA", "decrypt_state failed one-hot encoding check")
    c_p_decrypt_state_one_hot: cover property (p_decrypt_state_one_hot);

    // SANITY - `last_round` is correct
    property p_decrypt_last_round;
        @(posedge clk) sync_accept_on (rst)
        ct_hs |-> (!last_round)[*(LATENCY-1)] ##1 last_round ##1 !last_round;
    endproperty
    a_p_decrypt_last_round: assert property (p_decrypt_last_round)
    else `AES_SVA_ERR("AES_DECRYPT_SVA", "mismatch in last_round")
    c_p_decrypt_last_round: cover property (p_decrypt_last_round);

    // Coverage for back-to-back ciphertext
    c_p_decrypt_back_to_back: cover property (@(posedge clk) sync_reject_on (rst)
        ct_hs && $rose(pt_vld)
    );

endmodule
