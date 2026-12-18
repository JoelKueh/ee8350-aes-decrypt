// aes_env_pkg.sv
//
// Environment package for verifying the AES core.
//

`include "uvm_macros.svh"

package aes_env_pkg;

    import uvm_pkg::*;
    import Decrypt128_dpi_pkg::*;
    import Decrypt192_dpi_pkg::*;
    import Decrypt256_dpi_pkg::*;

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

    typedef logic [0:     127] ct_t;
    typedef logic [0:     127] pt_t;
    typedef logic [0:KEYLEN-1] kt_t;

    typedef virtual rv_if#(   128) txt_rv_vif_t;
    typedef virtual rv_if#(KEYLEN) key_rv_vif_t;

    `include "aes_rv_item.svh"

    typedef aes_rv_item#(   128) txt_item_t;
    typedef aes_rv_item#(KEYLEN) key_item_t;

    `include "aes_rv_seq.svh"
    `include "aes_vsqr.svh"
    `include "aes_burst_vseq.svh"
    `include "aes_simul_vseq.svh"
    `include "aes_kat_vseq.svh"
    `include "aes_vseq.svh"
    `include "aes_rv_drv.svh"
    `include "aes_rv_mon.svh"
    `include "aes_rv_agent.svh"
    `include "aes_sb.svh"
    `include "aes_env.svh"

    // Bit to disable coverage of Sboxes for the reset tests
    bit sbox_cov_en = 1'b1;

endpackage
