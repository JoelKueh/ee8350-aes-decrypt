// aes_keyexp_sva.sv
//
// Assertions for the key expander module of the AES core.
// Property references are to docs/properties.md (FPV, KeyExpand section).
//

`include "aes_sva_macros.svh"

module aes_keyexp_sva (
	input wire         clk,
	input wire         rst,

	input wire [0:3]   keyexp_state,
	input wire [0:7]   rcon,
	input wire         rkey_vld,
	input wire [0:127] rkey,
	input wire         kt_vld,
	input wire         kt_rdy
);

`ifndef FORMAL
    import uvm_pkg::*;
`endif
	import aes_pkg::*;

	wire s0    = ~|keyexp_state;
	wire kt_hs = kt_vld && kt_rdy;

    // FPV_PK1 - `keyexp_state` is S0 when coming out of reset
	property p_keyexp_reset;
        @(posedge clk) rst |=> s0;
	endproperty
	a_p_keyexp_reset: assert property (p_keyexp_reset)
	else `AES_SVA_ERR("AES_KEYEXP_SVA", "Reset failed")
	c_p_keyexp_reset: cover property (p_keyexp_reset);

    // FPV_PK2 - `keyexp_state` stays S0 until a handshake arrives on KT
    property p_keyexp_s0_stability;
        @(posedge clk) sync_accept_on (rst)
		(s0 && !kt_hs) |=> s0;
    endproperty
	a_p_keyexp_s0_stability: assert property (p_keyexp_s0_stability)
	else `AES_SVA_ERR("AES_KEYEXP_SVA", "KeyExpander state changed without a handshake on kt")
	c_p_keyexp_s0_stability: cover property (p_keyexp_s0_stability);

    // FPV_PK3 - `Rcon` is `8'h01` when `keyexp_state` is S0
    property p_keyexp_rcon;
        @(posedge clk) sync_accept_on (rst)
		s0 |-> (rcon == 8'h01);
    endproperty
	a_p_keyexp_rcon: assert property (p_keyexp_rcon)
	else `AES_SVA_ERR("AES_KEYEXP_SVA", "Rcon was not 8'h01 when KeyExpander was in S0")
	c_p_keyexp_rcon: cover property (p_keyexp_rcon);

    // FPV_PK4 - `rkey_vld` is high iff there is a handshake on KT or `keyexp_state` is not S0
    property p_keyexp_rkey_vld;
        @(posedge clk) sync_accept_on (rst)
        (kt_hs || !s0) == rkey_vld;
    endproperty
	a_p_keyexp_rkey_vld: assert property (p_keyexp_rkey_vld)
	else `AES_SVA_ERR("AES_KEYEXP_SVA", "Incorrect value on rkey_vld")
	c_p_keyexp_rkey_vld: cover property (p_keyexp_rkey_vld);

    // X-Propagation Checks
    property p_keyexp_data_x_prop;
        @(posedge clk) sync_accept_on (rst)
        rkey_vld |-> !$isunknown(rkey);
    endproperty
    a_p_keyexp_data_x_prop: assert property (p_keyexp_data_x_prop)
    else `AES_SVA_ERR("AES_KSCH_BUFFER_SVA", "Invalid data on ready/valid interface")
    c_p_keyexp_data_x_prop: cover property (p_keyexp_data_x_prop);

    property p_keyexp_valid_x_prop;
        @(posedge clk) sync_accept_on (rst)
        !$isunknown(rkey_vld);
    endproperty
    a_p_keyexp_valid_x_prop: assert property (p_keyexp_valid_x_prop)
    else `AES_SVA_ERR("AES_KSCH_BUFFER_SVA", "Invalid valid on ready/valid interface")
    c_p_keyexp_valid_x_prop: cover property (p_keyexp_valid_x_prop);

endmodule
