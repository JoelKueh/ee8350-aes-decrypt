// aes_decrypt_sva.sv
//
// Assertions for the decrypt module of the AES core.
// Property references are to docs/properties.md (FPV, Decrypt section).
//

`include "uvm_macros.svh"

module aes_decrypt_sva (
	input wire         clk,
	input wire         rst,

	input wire [14:0]  decrypt_state,
	input wire         rkey_vld,
	input wire         ct_vld,
	input wire         ct_rdy,
	input wire         pt_vld,
	input wire [0:127] pt
);

	import uvm_pkg::*;
	import aes_env_pkg::*;

	wire s0    = decrypt_state == 15'b1;
	wire ct_hs = ct_vld && ct_rdy;

	// FPV_LD1 - Reset to S0 and Output Clear
	// - FPV_AD1 — reset high on c0, low on c1
	property p_decrypt_reset;
		@(posedge clk) rst |=> (s0 && !pt_vld);
	endproperty
	a_p_decrypt_reset: assert property (p_decrypt_reset)
	else `uvm_error("AES_DECRYPT_SVA", "Reset failed for Decrypt module");
	c_p_decrypt_reset: cover property (p_decrypt_reset);

	// FPV_LD2 - ct_rdy high when in S0 with rkey_vld
	property p_decrypt_rdy;
		@(posedge clk) sync_accept_on (rst)
		(s0 && rkey_vld) |-> ct_rdy;
	endproperty
	a_p_decrypt_rdy: assert property (p_decrypt_rdy)
	else `uvm_error("AES_DECRYPT_SVA", "ct_rdy was low when decrypt state was S0 with rkey_vld");
	c_p_decrypt_rdy: cover property (p_decrypt_rdy);

	// FPV_LD3 - S0 Stability (No Handshake)
	// - FPV_AD2 — decrypt_state == S0 on c0
	// - FPV_AD3 — !(ct_vld && ct_rdy) on c0 (no handshake)
	// - FPV_AD4 — reset low on c0 and c1
	property p_decrypt_s0_stability;
		@(posedge clk) sync_accept_on (rst)
		(s0 && !ct_hs) |=> s0;
	endproperty
	a_p_decrypt_s0_stability: assert property (p_decrypt_s0_stability)
	else `uvm_error("AES_DECRYPT_SVA", "Decrypt moved out of S0 without a handshake on CT");
	c_p_decrypt_s0_stability: cover property (p_decrypt_s0_stability);

	// FPV_LD4 - Plaintext Output Stability (pt_vld and pt)
	// - FPV_AD5 — pt_vld == 1 on c0
	// - FPV_AD6 — no ct handshake on c0
	// - FPV_AD7 — reset low on c0 and c1
	property p_decrypt_output_stability;
		@(posedge clk) sync_accept_on (rst)
		(pt_vld && !ct_hs) |=> (pt_vld && $stable(pt));
	endproperty
	a_p_decrypt_output_stability: assert property (p_decrypt_output_stability)
	else `uvm_error("AES_DECRYPT_SVA", "pt_vld dropped or pt changed while idle");
	c_p_decrypt_output_stability: cover property (p_decrypt_output_stability);

    // Need another FPV here. It is the mirror of the KeyExpand valid check
    // You need to ensure that decrypt uses next_rkey properly (should be high entire decrypt)

	// Decrypt Transaction Coverage
	property p_decrypt_transaction;
		@(posedge clk) sync_accept_on (rst)
		ct_hs |-> ##LATENCY pt_vld;
	endproperty
	c_p_decrypt_transaction: cover property (p_decrypt_transaction);

	// NOTE: I need a return to initial state check in DPV to fully verify.
	// This check needs to verify that Decrypt state returns to S0.

endmodule
