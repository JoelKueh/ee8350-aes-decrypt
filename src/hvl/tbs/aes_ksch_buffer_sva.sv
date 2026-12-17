// aes_ksch_buffer_sva.sv
//
// Assertions for the KeyScheduleBuffer module of the AES core.
// Property references are to docs/properties.md (FPV, Decrypt section).
//

`include "uvm_macros.svh"

module aes_ksch_buffer_sva (
    input wire clk,
    input wire rst,

	input wire [0:127] rkey_in,
	input wire         rkey_vld_in,

	input wire [0:127] rkey_out,
	input wire         rkey_vld_out,
	input wire         next_rkey
); 

	import uvm_pkg::*;
	import aes_env_pkg::*;

	// Behavioral scoreboard to verify LIFO buffer behavior
    logic [127:0] exp_data[KSCH_BUFFER_DEPTH];
    integer exp_wr_ptr;
    integer exp_rd_ptr;
    always @(posedge clk) begin
        if (rst) begin
            exp_wr_ptr <= 0;
            exp_rd_ptr <= KSCH_BUFFER_DEPTH-1;
        end else begin
            // Write pointer advance
            if (rkey_vld_in) begin
                exp_data[exp_wr_ptr] <= rkey_in;
                exp_wr_ptr <= exp_wr_ptr + 1 == KSCH_BUFFER_DEPTH ? 0 : exp_wr_ptr + 1;
            end

            // Read pointer advance
            if (next_rkey) begin
                exp_rd_ptr <= exp_rd_ptr == 0 ? KSCH_BUFFER_DEPTH - 1 : exp_rd_ptr - 1;
            end
        end
    end

	// Reset to Empty - rkey_vld_out low after reset
	// - FPV_AB1 — reset high on c0, low on c1
	// - FPV_LB1 — buf_rkey_vld == 0 on c1
	property p_ksch_buffer_reset;
		@(posedge clk) rst |=> (rkey_vld_out == 0);
	endproperty
	a_p_ksch_buffer_reset: assert property (p_ksch_buffer_reset)
	else `uvm_error("AES_KSCH_BUFFER_SVA", "Buffer was not empty after reset");
	c_p_ksch_buffer_reset: cover property (p_ksch_buffer_reset);

	// Buffer Fillable - rkey_vld_out eventually high (liveness)
	// - FPV_AB2 — rkey_vld_in high from 0 to LATENCY - 1
	// - FPV_AB3 — reset low on cycles 0 to LATENCY
	// - FPV_LB2 — rkey_vld_out == 1 on cycle LATENCY iff not back-to-back fill.
	//   - With back-to-back fill (rkey_vld_in on LATENCY), rkey_vld_out stays low.
	property p_ksch_buffer_fillable;
		@(posedge clk) sync_accept_on (rst)
		rkey_vld_in[*LATENCY] |=> (rkey_vld_out == !rkey_vld_in);
	endproperty
	a_p_ksch_buffer_fillable: assert property (p_ksch_buffer_fillable)
	else `uvm_error("AES_KSCH_BUFFER_SVA", "Buffer failed to fill");
	c_p_ksch_buffer_fillable: cover property (p_ksch_buffer_fillable);

	// Valid Stability - rkey_vld_out stays high when rkey_vld_in and reset are low
	// - FPV_AB4 — rkey_vld_out == 1 on c0
	// - FPV_AB5 — rkey_vld_in == 0 on c0 and c1
	// - FPV_AB6 — reset low on c0 and c1
	// - FPV_LB3 — rkey_vld_out == 1 on c1
	property p_ksch_buffer_valid_stable;
		@(posedge clk) sync_accept_on (rst)
		(rkey_vld_out && !rkey_vld_in) ##1 (!rkey_vld_in) |-> rkey_vld_out;
	endproperty
	a_p_ksch_buffer_valid_stable: assert property (p_ksch_buffer_valid_stable)
	else `uvm_error("AES_KSCH_BUFFER_SVA", "Buffer valid out dropped without valid in");
	c_p_ksch_buffer_valid_stable: cover property (p_ksch_buffer_valid_stable);

	// Key Schedule Buffer Overwrite Protection
	// - FPV_LB? - A write is only legal if Decrypt will be finished with the buffer next cycle
	//   - This covers simultaneous handshake on ct and kt.
	//   - This also covers any handshake on kt what would overwrite a key that ct needs.
	property p_ksch_buffer_no_overwrite;
		@(posedge clk) sync_accept_on (rst)
		rkey_vld_in |=> (exp_rd_ptr == KSCH_BUFFER_DEPTH - 1);
	endproperty
	a_p_ksch_buffer_no_overwrite: assert property (p_ksch_buffer_no_overwrite)
	else `uvm_error("AES_KSCH_BUFFER_SVA", "Buffer was overwritten while decrypt was non-idle");
	c_p_ksch_buffer_no_overwrite: cover property (p_ksch_buffer_no_overwrite);

	// Reverse-Order Data Correctness - Symbolic Scoreboard
	// - Aux. state: write pointer exp_wr_ptr, read pointer exp_rd_ptr, data array exp_data.
	// - FPV_AB7 — rkey_vld_out high
	// - FPV_LB4 — rkey_out data matches scoreboard model
	//   - Proves all round keys are stored and delivered reverse order.
    property p_ksch_buffer_lifo;
        @(posedge clk) sync_accept_on (rst)
        rkey_vld_out |-> rkey_out == exp_data[exp_rd_ptr];
    endproperty
    a_p_ksch_buffer_lifo: assert property (p_ksch_buffer_lifo)
    else `uvm_error("AES_KSCH_BUFFER_SVA", "Buffer data missmatch");

	// Complete Key Schedule Write Coverage
	// - FPV_LB4 — rkey_out data matches scoreboard model
	//   - Coverage specifically for the write case
	property p_ksch_buffer_filled;
	    @(posedge clk) sync_accept_on (rst)
	    rkey_vld_in[*LATENCY];
	endproperty
	c_ksch_buffer_filled: cover property (p_ksch_buffer_filled);

	// Complete Key Schedule Read Coverage
	// - FPV_LB4 — rkey_out data matches scoreboard model
	//   - Coverage specifically for the read case
	property p_ksch_buffer_drained;
	    @(posedge clk) sync_accept_on (rst)
	    (rkey_vld_out && next_rkey)[*LATENCY];
	endproperty
	c_ksch_buffer_drained: cover property (p_ksch_buffer_drained);

	// Back-to-back Ciphertext Coverage
	// - FPV_LB4 — rkey_out data matches scoreboard model
	//   - Coverage specifically for the back-to-back read case
	property p_ksch_buffer_back_to_back;
	    @(posedge clk) sync_accept_on (rst)
	    (rkey_vld_out && next_rkey)[*LATENCY]
		##1
	    (rkey_vld_out && next_rkey)[*LATENCY];
	endproperty
	c_ksch_buffer_back_to_back: cover property (p_ksch_buffer_back_to_back);

	// Read-Pointer Wrap-Around Coverage
	// - FPV_AB8 — Read pointer reaches KSCH_BUFFER_DEPTH-1 with rkey_vld_in asserted
	// - FPV_LB5 — Read pointer returns with 0
	//   - Verified by FPV_LB4. Covered by the following cover property.
	property p_ksch_buffer_read_wrap;
		@(posedge clk) sync_accept_on (rst)
		(next_rkey && exp_rd_ptr == 0) |=> (exp_rd_ptr == KSCH_BUFFER_DEPTH - 1);
	endproperty
	c_p_ksch_buffer_read_wrap: cover property (p_ksch_buffer_read_wrap);

	// Write-Pointer Wrap-Around
	// - FPV_AB8 — Write pointer reaches KSCH_BUFFER_DEPTH-1 with rkey_vld_in asserted
	// - FPV_LB6 — Write pointer returns with 0
	//   - Verified by FPV_LB4. Covered by the following cover property.
	property p_ksch_buffer_write_wrap;
		@(posedge clk) sync_accept_on (rst)
		(rkey_vld_in && exp_wr_ptr == KSCH_BUFFER_DEPTH - 1) |=> (exp_wr_ptr == 0);
	endproperty
	c_p_ksch_buffer_write_wrap: cover property (p_ksch_buffer_write_wrap);

endmodule
