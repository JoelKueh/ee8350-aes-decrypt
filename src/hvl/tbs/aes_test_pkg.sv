// aes_test_pkg.sv
//
// Test package for verifying the AES core.
//

`include "uvm_macros.svh"

package aes_test_pkg;

	import uvm_pkg::*;
	import aes_env_pkg::*;

	`include "aes_base_test.svh"
	`include "aes_smoke_test.svh"
	`include "aes_directed_test.svh"

endpackage

