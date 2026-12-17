// aes_kat_vseq.svh
//
// Known answer test virtual sequence
//

class aes_kat_vseq extends uvm_sequence;
	`uvm_declare_p_sequencer(aes_vsqr#(aes_rv_item#(128), aes_rv_item#(KEYLEN)))
	`uvm_object_param_utils(aes_kat_vseq)

	`include "aes_vectors.svh"

	extern function new(string name = "aes_kat_vseq");
	extern task body();

	extern task send_kt(bit [0:KEYLEN-1] key);
	extern task send_ct(bit [0:127] ct);

	extern task run_128();
	extern task run_192();
	extern task run_256();
endclass

// Constructor: Creates a new virtual sequence
function aes_kat_vseq::new(string name = "aes_kat_vseq");
	super.new(name);
endfunction

// body: Drives data to the ct and kt sequencers.
task aes_kat_vseq::body();
	case (KEYLEN)
		128: run_128();
		192: run_192();
		256: run_256();
		default: `uvm_fatal("AES_KAT_VSEQ", $sformatf("Unsupported KEYLEN=%0d", KEYLEN))
	endcase
endtask

// send_kt: Sends one keytext item directly to the rv agent sequencer.
task aes_kat_vseq::send_kt(bit [0:KEYLEN-1] key);
	aes_rv_item#(KEYLEN) item = aes_rv_item#(KEYLEN)::type_id::create("item");
	item.data  = key;
	item.delay = 0;
	start_item(item, .sequencer(p_sequencer.kt_sqr));
	finish_item(item);
endtask

// send_ct: Sends one ciphertext item directly to the rv agent sequencer.
task aes_kat_vseq::send_ct(bit [0:127] ct);
	aes_rv_item#(128) item = aes_rv_item#(128)::type_id::create("item");
	item.data  = ct;
	item.delay = 0;
	start_item(item, .sequencer(p_sequencer.ct_sqr));
	finish_item(item);
endtask

// run_128: Runs the full 128-bit test vector suite.
task aes_kat_vseq::run_128();
	// FIPS197 Sample Vector Test
	send_kt(FIPS197_128_kt[0]);
	send_ct(FIPS197_128_ct[0]);

	// ECB-AES128.Decrypt Sample Vector Test
	send_kt(ECBDecrypt_128_kt);
	foreach (ECBDecrypt_128_ct[i]) send_ct(ECBDecrypt_128_ct[i]);

	// GFSbox Known Answer Test
	send_kt(GFSbox_128_kt);
	foreach (GFSbox_128_ct[i]) send_ct(GFSbox_128_ct[i]);

	// KeySbox Known Answer Test
	foreach (KeySbox_128_kt[i]) begin
		send_kt(KeySbox_128_kt[i]);
		send_ct(KeySbox_128_ct[i]);
	end

	// VarTxt Known Answer Test
	send_kt(VarTxt_128_kt);
	foreach (VarTxt_128_ct[i]) send_ct(VarTxt_128_ct[i]);

	// VarKey Known Answer Test
	foreach (VarKey_128_kt[i]) begin
		send_kt(VarKey_128_kt[i]);
		send_ct(VarKey_128_ct[i]);
	end
endtask

// run_192: Runs the full 192-bit test vector suite.
task aes_kat_vseq::run_192();
	// FIPS197 Sample Vector Test
	send_kt(FIPS197_192_kt[0]);
	send_ct(FIPS197_192_ct[0]);

	// ECB-AES192.Decrypt Sample Vector Test
	send_kt(ECBDecrypt_192_kt);
	foreach (ECBDecrypt_192_ct[i]) send_ct(ECBDecrypt_192_ct[i]);

	// GFSbox Known Answer Test
	send_kt(GFSbox_192_kt);
	foreach (GFSbox_192_ct[i]) send_ct(GFSbox_192_ct[i]);

	// KeySbox Known Answer Test
	foreach (KeySbox_192_kt[i]) begin
		send_kt(KeySbox_192_kt[i]);
		send_ct(KeySbox_192_ct[i]);
	end

	// VarTxt Known Answer Test
	send_kt(VarTxt_192_kt);
	foreach (VarTxt_192_ct[i]) send_ct(VarTxt_192_ct[i]);

	// VarKey Known Answer Test
	foreach (VarKey_192_kt[i]) begin
		send_kt(VarKey_192_kt[i]);
		send_ct(VarKey_192_ct[i]);
	end
endtask

// run_256: Runs the full 256-bit test vector suite.
task aes_kat_vseq::run_256();
	// FIPS197 Sample Vector Test
	send_kt(FIPS197_256_kt[0]);
	send_ct(FIPS197_256_ct[0]);

	// ECB-AES256.Decrypt Sample Vector Test
	send_kt(ECBDecrypt_256_kt);
	foreach (ECBDecrypt_256_ct[i]) send_ct(ECBDecrypt_256_ct[i]);

	// GFSbox Known Answer Test
	send_kt(GFSbox_256_kt);
	foreach (GFSbox_256_ct[i]) send_ct(GFSbox_256_ct[i]);

	// KeySbox Known Answer Test
	foreach (KeySbox_256_kt[i]) begin
		send_kt(KeySbox_256_kt[i]);
		send_ct(KeySbox_256_ct[i]);
	end

	// VarTxt Known Answer Test
	send_kt(VarTxt_256_kt);
	foreach (VarTxt_256_ct[i]) send_ct(VarTxt_256_ct[i]);

	// VarKey Known Answer Test
	foreach (VarKey_256_kt[i]) begin
		send_kt(VarKey_256_kt[i]);
		send_ct(VarKey_256_ct[i]);
	end
endtask
