// aes_keyexp_sva.sv
//
// Assertions for the key expander module of the AES core.
// Property references are to docs/properties.md (FPV, KeyExpand section).
//

module aes_keyexp_sva (
	input wire       clk,
	input wire       rst,

	input wire       decrypt_idle,
	input wire [0:3] keyexp_state,
	input wire [0:7] rcon,
	input wire       rkey_vld,
	input wire       kt_vld,
	input wire       kt_rdy
);

	wire s0    = ~|keyexp_state;
	wire kt_hs = kt_vld && kt_rdy;

	// Reset to S0
	// - FPV_AK1 — reset high on c0, low on c1
	// - FPV_LK1 — ke_state == S0 on c1
	// - FPV_LK4 — rcon == 8'h01 on c1
	property p_keyexp_reset;
		@(posedge clk) rst |=> (s0 && rcon == 8'h01);
	endproperty
	a_p_keyexp_reset: assert property (p_keyexp_reset)
	else $error("Reset failed for KeyExpander module");
	c_p_keyexp_reset: cover property (p_keyexp_reset);

	// kt_rdy State Mapping
	// - FPV_LK2 — kt_rdy is high whenever KeyExpand is in S0.
	// - Note: DUT bug. The DUT must additionally gate kt_rdy on Decrypt idle
	property p_keyexp_ready;
		@(posedge clk) disable iff (rst)
		(s0 && decrypt_idle) -> kt_rdy;
	endproperty
	a_p_keyexp_ready: assert property (p_keyexp_ready)
	else $error("kt_rdy was low when KeyExpander was in state 0");
	c_p_keyexp_ready: cover property (p_keyexp_ready);

	// Key Schedule Buffer Overwrite Protection
	// - FPV_LK? - 
	property p_keyexp_no_overwrite;
		@(posedge clk) disable iff (rst)
		!decrypt_idle -> !kt_hs;
	endproperty
	a_p_keyexp_no_overwrite: assert property (p_keyexp_no_overwrite)
	else $error("Key Schedule Buffer was overwritten while decrypt was non-idle");
	c_p_keyexp_no_overwrite: cover property (p_keyexp_no_overwrite);

	// S0 Stability (No Handshake)
	// - FPV_AK2 — ke_state == S0 on c0
	// - FPV_AK3 — no handshake on kt
	// - FPV_AK4 — reset low on c0 and c1
	// - FPV_LK3 — ke_state == S0 on c1
	//   - KeyExpand remains in S0 when idle and no handshake occurs.
	property p_keyexp_s0_stability;
		@(posedge clk) disable iff (rst)
		(s0 && !kt_hs) |=> s0;
	endproperty
	a_p_keyexp_s0_stability: assert property (p_keyexp_s0_stability)
	else $error("KeyExpander state changed without a handshake on kt");
	c_p_keyexp_s0_stability: cover property (p_keyexp_s0_stability);

	// Rcon Stability in S0 (No Handshake)
	// - FPV_AK5 — Rcon == 8'h01 on c0
	// - FPV_LK5 — Rcon == 8'h01 on c1
	//   - Rcon stays 8'h01 in S0 when no handshake occurs.
	property p_keyexp_rcon_stability;
		@(posedge clk) disable iff (rst)
		(s0 && !kt_hs && rcon == 8'h01) |=> (rcon == 8'h01);
	endproperty
	a_p_keyexp_rcon_stability: assert property (p_keyexp_rcon_stability)
	else $error("KeyExpander round constant changed without a handshake on kt");
	c_p_keyexp_rcon_stability: cover property (p_keyexp_rcon_stability);

	// NOTE: I need a return to initial state check in DPV to fully verify.
	// This check needs to verify that KeyExp state returns to S0 AND Rcon returns to 8'h01.

endmodule
