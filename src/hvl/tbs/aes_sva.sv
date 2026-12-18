// aes_sva.sv
//
// Top-level assertions for the AES core.
// Property references are to docs/properties.md (FPV, Top section).
//

`include "aes_sva_macros.svh"

module aes_sva (
    input wire         clk,
    input wire         rst,

    input wire [14:0]  decrypt_state,
    input wire         decrypt_last,
	input wire [0:3]   keyexp_state,
    input wire         rkey_vld,
    input wire         ct_vld,
    input wire         ct_rdy,
    input wire         kt_rdy,
    input wire         pt_vld,
    input wire [0:127] pt
);

`ifndef FORMAL
    import uvm_pkg::*;
`endif
    import aes_pkg::*;

    wire decrypt_s0 = decrypt_state == 15'b1;
    wire keyexp_s0  = keyexp_state  == 4'b0;
    wire ct_hs      = ct_vld && ct_rdy;

    logic exp_pt_vld;
    always_ff @(posedge clk) begin
        if (rst)
            exp_pt_vld <= 1'b0;
        else if (ct_hs)
            exp_pt_vld <= 1'b0;
        else if (decrypt_last)
            exp_pt_vld <= 1'b1;
    end

    // FPV_PT1 - `ct_rdy` is high iff `decrypt_state` is S0 and `rkey_vld` is high
    property p_aes_ct_rdy;
        @(posedge clk) sync_accept_on (rst)
        (decrypt_s0 && rkey_vld) == ct_rdy;
    endproperty
    a_p_aes_ct_rdy: assert property (p_aes_ct_rdy)
    else `AES_SVA_ERR("AES_SVA", "Illegal behavior for ct_rdy")

    // FPV_PT2 - `kt_rdy` is high iff `keyexp_state` is S0 and `decrypt_state` idle or on its last round
    property p_aes_kt_rdy;
        @(posedge clk) sync_accept_on (rst)
        (keyexp_s0 && (decrypt_s0 || decrypt_last)) == kt_rdy;
    endproperty
    a_p_aes_kt_rdy: assert property (p_aes_kt_rdy)
    else `AES_SVA_ERR("AES_SVA", "Illegal behavior for kt_rdy")

    // FPV_PT3 - `pt_vld` is low after reset
    // FPV_PT4 - `pt_vld` rises iff decryption is complete
    // FPV_PT5 - `pt_vld` falls iff handshake is observed on `ct`
    property p_aes_pt_vld;
        @(posedge clk) sync_accept_on (rst)
        pt_vld == exp_pt_vld;
    endproperty
    a_p_aes_pt_vld: assert property (p_aes_pt_vld)
    else `AES_SVA_ERR("AES_SVA", "pt_vld mismatch")

    // FPV_PT6 - `pt` is stable when `pt_vld` is high and there is no handshake on `ct`
    property p_aes_pt_stable;
        @(posedge clk) sync_accept_on (rst)
        (pt_vld && !ct_hs) |=> $stable(pt);
    endproperty
    a_p_aes_pt_stable: assert property (p_aes_pt_stable)
    else `AES_SVA_ERR("AES_SVA", "pt_stable mismatch")
    c_p_aes_pt_stable: cover property (p_aes_pt_stable);

endmodule
