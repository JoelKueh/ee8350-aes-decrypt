// sync_reset_bfm.sv
//
// Interface for a generic testbench-driven synchronous reset signal.
// Starts in high-impedance state.
//

interface sync_reset_bfm #(
	parameter logic INIT_VAL = 1'b1
) (
	input  logic clk,
	output logic rst = INIT_VAL
);

	clocking drv_cb @(posedge clk);
        default input #1step;
		output rst;
	endclocking

	clocking mon_cb @(posedge clk);
        default input #1step;
		input  rst;
	endclocking

	task automatic drive(input logic value);
		drv_cb.rst <= value;
		@(drv_cb);
	endtask

	function automatic read();
		return mon_cb.rst;
	endfunction

endinterface
