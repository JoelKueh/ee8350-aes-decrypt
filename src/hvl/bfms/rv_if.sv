// rv_if.sv
//
// Interface for a generic ready/valid interface.
// Implements a pin-level X-Propagation check.
//

`include "uvm_macros.svh"

interface rv_if#(
    parameter int DATA_W
) (
    input wire clk,
    input wire rst
);

	import uvm_pkg::*;

    // Signal declarations
    wire              valid;
    wire              ready;
    wire [DATA_W-1:0] data;

    // Modport definitions
    modport mstr (
        input  ready,
        output valid, data
    );

    modport slv (
        input  valid, data,
        output ready
    );

    // Clocking block definitions
    clocking mon_cb @(posedge clk);
        default input #1step;
		input valid, data, ready, rst;
    endclocking

    clocking mstr_cb @(posedge clk);
        default input #1step output #1;
        input ready, rst;
        output valid, data;
    endclocking

    clocking slv_cb @(posedge clk);
        default input #1step output #1;
        input valid, data;
        output ready;
    endclocking

    // Reusable interface monitoring/driving tasks
	task automatic wait_delay(int unsigned delay);
		repeat (delay) @(mon_cb);
	endtask

	task automatic wait_for_reset(bit value);
		forever begin
			@(mon_cb)
			if (mon_cb.rst === value)
				break;
		end
	endtask

    task automatic wait_handshake();
        forever begin
            @(mon_cb);
            if (mon_cb.ready === 1'b1 && mon_cb.valid === 1'b1)
                break;
        end
    endtask

    task automatic get_data(inout logic [DATA_W-1:0] data_out);
        wait_handshake();
        data_out = mon_cb.data;
    endtask

    task automatic drive_data(input logic [DATA_W-1:0] data_in);
        mstr_cb.valid <= 1'b1;
        mstr_cb.data  <= data_in;
        wait_handshake();
        mstr_cb.valid <= 1'b0;
        mstr_cb.data  <= 'x;
    endtask

    task automatic drive_ready(input bit ready);
        slv_cb.ready <= ready;
        @(slv_cb);
    endtask

	task automatic reset_mstr_signals();
		mstr_cb.valid <= '0;
		mstr_cb.data  <= 'x;
	endtask

	task automatic reset_slv_signals();
		slv_cb.ready <= '0;
	endtask

    // Ready/Valid X-Propagation assertion.
    property p_rv_data_x_prop;
        @(posedge clk) sync_accept_on (rst)
        valid |-> !$isunknown(data);
    endproperty
    a_p_rv_data_x_prop: assert property (p_rv_data_x_prop)
    else `uvm_error("RV_IF", "Invalid data on ready/valid interface");
    c_p_rv_data_x_prop: cover property (p_rv_data_x_prop);

    property p_rv_valid_x_prop;
        @(posedge clk) sync_accept_on (rst)
        !$isunknown(valid);
    endproperty
    a_p_rv_valid_x_prop: assert property (p_rv_valid_x_prop)
    else `uvm_error("RV_IF", "Invalid valid on ready/valid interface");
    c_p_rv_valid_x_prop: cover property (p_rv_valid_x_prop);

    property p_rv_ready_x_prop;
        @(posedge clk) sync_accept_on (rst)
        !$isunknown(ready);
    endproperty
    a_p_rv_ready_x_prop: assert property (p_rv_ready_x_prop)
    else `uvm_error("RV_IF", "Invalid ready on ready/valid interface");
    c_p_rv_ready_x_prop: cover property (p_rv_ready_x_prop);

endinterface
