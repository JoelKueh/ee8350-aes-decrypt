// aes_sbox_cov.sv
//
// Coverage module for the sbox transform.
//

module aes_sbox_cov import aes_env_pkg::*; (
	input wire       clk,
	input wire       rst,
	input wire       en,
	input wire [7:0] b
);

	covergroup aes_cg @(posedge clk iff (!rst && en && sbox_cov_en));
		option.per_instance = 1;
		cp_values: coverpoint b {
			option.auto_bin_max = 256; // Cover all possible values
		}
	endgroup

	aes_cg cg = new();

endmodule
