// aes_pkg.sv
//
// Generic package for verifying the AES core.
//

package aes_pkg;

    // Overridable key length parameter
    `ifdef P_KEYLEN
        parameter int KEYLEN = `P_KEYLEN;
    `else
        parameter int KEYLEN = 128;
    `endif

    // verilog_format: off
    parameter int KSCH_BUFFER_DEPTH =
        (KEYLEN == 128) ? 11 :
        (KEYLEN == 192) ? 13 :
        (KEYLEN == 256) ? 15 : 0;

    parameter int LATENCY =
        (KEYLEN == 128) ? 11 :
        (KEYLEN == 192) ? 13 :
        (KEYLEN == 256) ? 15 : 0;
    // verilog_format: on

endpackage
