// aes_cov.sv
//
// Top level-coverage for the AES core.
//

module aes_cov (
	input wire clk
);

    // Define saturating cycle count trackers for transaction progress.
    int cyc_past_ct_hs;
    int cyc_past_kt_hs;

    // Update the counters on the clock edge.
    always @(posedge clk) begin
    end

    // Define a covergroup for each of the coverage items.
    covergroup aes_cg;
    endgroup

    // Sample the covergroup on the clock edge.
    always @(posedge clk) begin
    end

endmodule
