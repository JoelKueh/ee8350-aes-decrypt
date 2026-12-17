// aes_cov.sv
//
// Top level-coverage for the AES core.
//

`include "uvm_macros.svh"

module aes_cov import aes_env_pkg::*; #(
	parameter int MAX_DELAY = 18
) (
	input wire clk,
	input wire rst,

	input wire ct_vld,
	input wire ct_rdy,
	input wire kt_vld,
	input wire kt_rdy
);

    // Define saturating cycle count trackers for transaction progress.
    int unsigned cyc_past_ct_hs;
    int unsigned cyc_past_kt_hs;
	bit          ct_seen_hs;
	bit          kt_seen_hs;

	// Saturating back-to-back ciphertext count.
	int unsigned back_to_back_ct_cnt;

	// Trackers to prevent false coverage on vld.
	bit ct_vld_prev, ct_hs_prev;
	bit kt_vld_prev, kt_hs_prev;
	bit rst_prev;

	// Check when vld/rst was asserted instead of just checking if it is high.
	wire ct_vld_start = !rst && ct_vld && (!ct_vld_prev || ct_hs_prev);
	wire kt_vld_start = !rst && kt_vld && (!kt_vld_prev || kt_hs_prev);
	wire rst_start    = rst && !rst_prev;

	// Handshake helpers
	wire ct_hs = ct_vld && ct_rdy;
	wire kt_hs = kt_vld && kt_rdy;

	// Define a covergroup for edge cases on simultaneous control signals.
	covergroup cg_simul;
		cp_ct_vld_on_ct_hs: coverpoint ct_vld iff (!rst && kt_hs) {
			bins asserted = {1'b1};
		}

		cp_kt_vld_on_ct_hs: coverpoint kt_vld iff (!rst && ct_hs) {
			// NOTE: kt_vld_on_ct_hs is impossible as ct_rdy is gated on !kt_vld.
			// kt_hs takes precedence when ct_hs and kt_hs are both possible simultaneously.
			illegal_bins asserted = {1'b1};
		}

		cp_rst_on_hs: coverpoint {ct_hs, kt_hs} iff (rst) {
			bins ct = {2'b10};
			bins kt = {2'b01};
		}
	endgroup

    // Define a covergroup for post handshake delay timing
    covergroup cg_timing;
		option.per_instance = 1;

		cp_ct_delay: coverpoint cyc_past_ct_hs iff (ct_seen_hs) {
			bins cycles[] = {[0:MAX_DELAY]};
		}

		cp_kt_delay: coverpoint cyc_past_kt_hs iff (kt_seen_hs) {
			bins cycles[] = {[0:MAX_DELAY]};
		}
    endgroup

	// Define a covergroup for back-to-back ciphertext
	covergroup cg_back_to_back_ct;
		cp_back_to_back_len: coverpoint back_to_back_ct_cnt {
			bins single    = {0};
			bins burst_mid = {[1:14]};
			bins burst_hi  = {15};
		}

		cp_ct_delay: coverpoint cyc_past_ct_hs iff (ct_seen_hs) {
			bins cycles[] = {[0:MAX_DELAY]};
		}

		cx_back_to_back_x_delay: cross cp_back_to_back_len, cp_ct_delay {
			// NOTE: KeyExpand has to wait LATENCY-1 cycles to start processing kt.
			// ct_vld is necessarily after kt_hs and therefore small ct_hs delays are illegal.
			illegal_bins single_during_decrypt =
				binsof(cp_back_to_back_len.single) &&
                binsof(cp_ct_delay) intersect {[0:LATENCY-2]};
		}
	endgroup

	// Instantiate the covergroups
	cg_simul simul 			= new();
	cg_timing ct_vld_timing = new();
	cg_timing kt_vld_timing = new();
	cg_timing rst_timing    = new();
	cg_back_to_back_ct b2b  = new();

	// Set the initial values for the counters
	initial begin
		cyc_past_ct_hs = 0;
		cyc_past_kt_hs = 0;
		ct_seen_hs = 0;
		kt_seen_hs = 0;
		back_to_back_ct_cnt = 0;
	end

    always @(posedge clk) begin
		// Sample the current values before the counters are updated
		simul.sample();
		if (ct_vld_start) ct_vld_timing.sample();
		if (kt_vld_start) kt_vld_timing.sample();
		if (rst_start)    rst_timing.sample();
		if (ct_vld_start) b2b.sample();

		// Update the saturating counters
		rst_prev <= rst;
		if (rst) begin
			ct_vld_prev    <= 1'b0;
			ct_hs_prev     <= 1'b0;
			kt_vld_prev    <= 1'b0;
			kt_hs_prev     <= 1'b0;

			cyc_past_ct_hs <= 0;
			cyc_past_kt_hs <= 0;
			ct_seen_hs     <= 1'b0;
			kt_seen_hs     <= 1'b0;
			back_to_back_ct_cnt <= 0;
		end else begin
			// NOTE: Simultaneous ciphertext/keytext handshake should be impossible
			// Checked in aes_sva.sv

			// Update the previous value trackers
			ct_vld_prev <= ct_vld;
			ct_hs_prev  <= ct_hs;
			kt_vld_prev <= kt_vld;
			kt_hs_prev  <= kt_hs;

			// Update the ciphertext counters
			if (ct_hs) begin
				cyc_past_ct_hs <= 0;
				ct_seen_hs     <= 1'b1;
				back_to_back_ct_cnt <= (back_to_back_ct_cnt < 15) ? back_to_back_ct_cnt + 1 : 15;
			end else if (ct_seen_hs && cyc_past_ct_hs < MAX_DELAY) begin
				cyc_past_ct_hs <= cyc_past_ct_hs + 1;
			end

			// Update the keytext counters
			if (kt_hs) begin
				cyc_past_kt_hs <= 0;
				kt_seen_hs     <= 1'b1;
				back_to_back_ct_cnt <= 0;
			end else if (kt_seen_hs && cyc_past_kt_hs < MAX_DELAY) begin
				cyc_past_kt_hs <= cyc_past_kt_hs + 1;
			end
		end
    end

endmodule
