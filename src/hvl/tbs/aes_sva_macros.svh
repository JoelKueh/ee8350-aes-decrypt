`ifdef FORMAL
    `define AES_SVA_ERR(ID, MSG) ;
`else
    `include "uvm_macros.svh"
    `define AES_SVA_ERR(ID, MSG) `uvm_error(ID, MSG)
`endif
