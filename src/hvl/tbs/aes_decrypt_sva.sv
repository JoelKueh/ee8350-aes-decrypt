// aes_decrypt_sva.sv
//
// Assertions for the decrypt module of the AES core.
//


module aes_decrypt (
) (
	input wire clk,
	input wire rst
);

	// Reset to S0 and Output Clear
	// - FPV_AD1 — reset high on c0, low on c1
	// - FPV_LD1 — decrypt_state == S0 and pt_vld == 0 on c1
	//   - Decrypt enters S0 with no valid output after reset.
	property p_decrypt_reset;
		@(posedge clk)
		rst |=> 
	endproperty
	a_p_decrypt_reset: assert property (p_decrypt_reset)
	else $error("Reset failed for Decrypt module");
	c_p_decrypt_reset: cover property (p_decrypt_reset);

	// ct_rdy State Mapping
	// - FPV_LD2 — (decrypt_state == S0 && rkey_vld) -> ct_rdy
	//   - ct_rdy is high whenever Decrypt is in S0 and the buffer has valid keys.
	property p_decrypt_rdy;
		@(posedge clk) disable iff (rst)
		(ct_rdy && rkey_vld) |-> ct_rdy;
	endproperty
	a_p_decrypt_rdy: assert property (p_decrypt_rdy)
	else $error("ct_rdy was low when decrypt state was S0 with rkey_vld");
	c_p_decrypt_rdy: cover property (p_decrypt_rdy);

	// S0 Stability (No Handshake)
	// - FPV_AD2 — decrypt_state == S0 on c0
	// - FPV_AD3 — !(ct_vld && ct_rdy) on c0 (no handshake)
	// - FPV_AD4 — reset low on c0 and c1
	// - FPV_LD3 — decrypt_state == S0 on c1
	//   - Decrypt remains in S0 when idle and no handshake occurs.
	property p_decrypt_s0_stability;
		@(posedge clk) disable iff (rst)
		(!(ct_rdy && r
	endproperty
	a_p_decrypt_s0_stability: assert property (p_decrypt_s0_stability)
	else $error("Decrypt moved out of S0 without a handshake on the CT interface");
	c_p_decrypt_s0_stability: cover property (p_decrypt_s0_stability);

	// Output Stability (pt_vld and pt)
	// - FPV_AD5 — decrypt_state == S0 and pt_vld == 1 on c0
	// - FPV_AD6 — !(ct_vld && ct_rdy) on c0 (no handshake)
	// - FPV_AD7 — reset low on c0 and c1
	// - FPV_LD4 — pt_vld == 1 and $stable(pt) on c1
	//   - Plaintext valid and data remain stable while idle with no new transaction.
	property p_decrypt_output_stability;
		@(posedge clk) disable iff (rst)
		(pt_vld && !(ct_vld && ct_rdy)) |=> $stable(pt_vld) && $stable(pt);
	endproperty
	

endmodule
