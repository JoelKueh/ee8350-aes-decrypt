// aes_ksch_buffer_sva.sv
//
// Assertions for the KeyScheduleBuffer module of the AES core.
// Property references are to docs/properties.md (FPV, Key Schedule Buffer section).
//

`include "aes_sva_macros.svh"

module aes_ksch_buffer_sva (
    input wire clk,
    input wire rst,

	input wire [0:127] rkey_in,
	input wire         rkey_vld_in,

	input wire [0:127] rkey_out,
	input wire         rkey_vld_out,
	input wire         next_rkey,

    input wire         kt_vld,
    input wire         kt_rdy
); 

`ifndef FORMAL
    import uvm_pkg::*;
`endif
    import aes_pkg::*;

	// Behavioral scoreboard to verify LIFO buffer behavior
    logic [0:127] exp_data[KSCH_BUFFER_DEPTH];
    logic [$clog2(KSCH_BUFFER_DEPTH)-1:0] exp_wr_ptr;
    logic [$clog2(KSCH_BUFFER_DEPTH)-1:0] exp_rd_ptr;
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

    // Helper signals
    wire buffer_filled = rkey_vld_in && (exp_wr_ptr == KSCH_BUFFER_DEPTH - 1);
    wire kt_hs         = kt_vld && kt_rdy;
    logic exp_buf_full;

    always_ff @(posedge clk) begin
        if (rst)
            exp_buf_full <= 1'b0;
        else if (buffer_filled)
            exp_buf_full <= 1'b1;
        else if (kt_hs)
            exp_buf_full <= 1'b0;
    end

    // FPV_GB1 - `rkey_vld_out` is high iff the buffer holds a complete, valid schedule (all in one property)
    // - FPV_PB1 - `rkey_vld_out` is low after reset
    // - FPV_PB2 - `rkey_vld_out` rises iff the buffer is filled and no handshake occurs on kt
    // - FPV_PB3 - `rkey_vld_out` falls iff a handshake occurs on kt
    property p_ksch_buffer_vld;
        @(posedge clk) sync_accept_on (rst)
        rkey_vld_out == (exp_buf_full && !kt_hs);
    endproperty
	a_p_ksch_buffer_vld: assert property (p_ksch_buffer_vld)
	else `AES_SVA_ERR("AES_KSCH_BUFFER_SVA", "rkey_vld_out did not match expected value")

    // FPV_PB4 - The key schedule buffer obeys LIFO ordering
    property p_ksch_buffer_lifo;
        @(posedge clk) sync_accept_on (rst)
        rkey_vld_out |-> rkey_out == exp_data[exp_rd_ptr];
    endproperty
    a_p_ksch_buffer_lifo: assert property (p_ksch_buffer_lifo)
    else `AES_SVA_ERR("AES_KSCH_BUFFER_SVA", "Buffer data mismatch")

    // FPV_PB5 - The key schedule cannot be overwritten mid-decryption
	property p_ksch_buffer_no_overwrite;
		@(posedge clk) sync_accept_on (rst)
		rkey_vld_in |=> (exp_rd_ptr == KSCH_BUFFER_DEPTH - 1);
	endproperty
	a_p_ksch_buffer_no_overwrite: assert property (p_ksch_buffer_no_overwrite)
	else `AES_SVA_ERR("AES_KSCH_BUFFER_SVA", "Buffer was overwritten while decrypt was non-idle")
	c_p_ksch_buffer_no_overwrite: cover property (p_ksch_buffer_no_overwrite);

	// Complete Key Schedule Write Coverage
	property p_ksch_buffer_filled;
	    @(posedge clk) sync_reject_on (rst)
	    rkey_vld_in[*LATENCY];
	endproperty
	c_ksch_buffer_filled: cover property (p_ksch_buffer_filled);

	// Complete Key Schedule Read Coverage
	property p_ksch_buffer_drained;
	    @(posedge clk) sync_reject_on (rst)
	    (rkey_vld_out && next_rkey)[*LATENCY];
	endproperty
	c_ksch_buffer_drained: cover property (p_ksch_buffer_drained);

	// Back-to-back Ciphertext Coverage
	property p_ksch_buffer_back_to_back;
	    @(posedge clk) sync_reject_on (rst)
	    (rkey_vld_out && next_rkey)[*LATENCY]
		##1
	    (rkey_vld_out && next_rkey)[*LATENCY];
	endproperty
	c_ksch_buffer_back_to_back: cover property (p_ksch_buffer_back_to_back);

	// Read-Pointer Wrap-Around Coverage
	property p_ksch_buffer_read_wrap;
		@(posedge clk) sync_reject_on (rst)
		(next_rkey && exp_rd_ptr == 0) |=> (exp_rd_ptr == KSCH_BUFFER_DEPTH - 1);
	endproperty
	c_p_ksch_buffer_read_wrap: cover property (p_ksch_buffer_read_wrap);

	// Write-Pointer Wrap-Around
	property p_ksch_buffer_write_wrap;
		@(posedge clk) sync_reject_on (rst)
		(rkey_vld_in && exp_wr_ptr == KSCH_BUFFER_DEPTH - 1) |=> (exp_wr_ptr == 0);
	endproperty
	c_p_ksch_buffer_write_wrap: cover property (p_ksch_buffer_write_wrap);

    // X-Propagation Checks
    property p_ksch_buffer_data_x_prop;
        @(posedge clk) sync_accept_on (rst)
        rkey_vld_out |-> !$isunknown(rkey_out);
    endproperty
    a_p_ksch_buffer_data_x_prop: assert property (p_ksch_buffer_data_x_prop)
    else `AES_SVA_ERR("AES_KSCH_BUFFER_SVA", "Invalid data on ready/valid interface")
    c_p_ksch_buffer_data_x_prop: cover property (p_ksch_buffer_data_x_prop);

    property p_ksch_buffer_valid_x_prop;
        @(posedge clk) sync_accept_on (rst)
        !$isunknown(rkey_vld_out);
    endproperty
    a_p_ksch_buffer_valid_x_prop: assert property (p_ksch_buffer_valid_x_prop)
    else `AES_SVA_ERR("AES_KSCH_BUFFER_SVA", "Invalid valid on ready/valid interface")
    c_p_ksch_buffer_valid_x_prop: cover property (p_ksch_buffer_valid_x_prop);

endmodule
