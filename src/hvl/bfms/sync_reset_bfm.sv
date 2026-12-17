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

	task automatic wait_delay(int unsigned delay);
		repeat (delay) @(mon_cb);
	endtask

	task automatic drive(input logic value);
		drv_cb.rst <= value;
		@(drv_cb);
	endtask

	task automatic do_reset(input int unsigned cycles = 5);
		drv_cb.rst <= 1'b1;
		repeat (cycles) @(drv_cb);
		drv_cb.rst <= 1'b0;
		@(drv_cb);
	endtask

	function automatic read();
		return mon_cb.rst;
	endfunction

endinterface
