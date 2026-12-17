// aes_sb.sv
//
// Top-level scoreboard for verifying the AES core. Verifies ovserved CT, KT, and PT
// against a MATLAB model using DPI-C.
//

class aes_sb extends uvm_component;
	`uvm_component_utils(aes_sb)

	`uvm_analysis_imp_decl(_ct)
	`uvm_analysis_imp_decl(_kt)
	`uvm_analysis_imp_decl(_pt)

	kt_t kt;       // Current key text in use by the decrypt engine
	kt_t kt_prev;  // Key text that will be used on the next cycle
	kt_t kt_time;  // Time that kt was updated in kt_
	pt_t exp_q[$]; // Expected queue of plaintext at the output

	chandle aes_reference;
	int pending_cnt;

	uvm_analysis_imp_ct#(txt_item_t, aes_sb) ct_ap;
	uvm_analysis_imp_kt#(key_item_t, aes_sb) kt_ap;
	uvm_analysis_imp_pt#(txt_item_t, aes_sb) pt_ap;

	extern function new(string name, uvm_component parent);
	extern virtual function void build_phase(uvm_phase phase);
	extern virtual function void check_phase(uvm_phase phase);
	extern virtual function void final_phase(uvm_phase phase);

	extern function void clear();
	extern task wait_for_done();

	extern function void write_ct(txt_item_t item);
	extern function void write_kt(key_item_t item);
	extern function void write_pt(txt_item_t item);

	extern function pt_t predict_pt(ct_t ct, kt_t kt);
endclass

// Constructor: Creates a new instance of the aes_scoreboard
function aes_sb::new(string name, uvm_component parent);
	super.new(name, parent);
	pending_cnt = 0;
endfunction

// build_phase: Initializes the C model and instantiates the analysis ports
function void aes_sb::build_phase(uvm_phase phase);
	super.build_phase(phase);

	ct_ap = new("ct_ap", this);
	kt_ap = new("kt_ap", this);
	pt_ap = new("pt_ap", this);

	if (KEYLEN == 128) begin
		aes_reference = DPI_Decrypt128_initialize(aes_reference);
	end else if (KEYLEN == 192) begin
		aes_reference = DPI_Decrypt192_initialize(aes_reference);
	end else if (KEYLEN == 256) begin
		aes_reference = DPI_Decrypt256_initialize(aes_reference);
	end else begin
		`uvm_fatal("AES_SB", "Invalid KEYLEN parameterization")
	end
endfunction

// check_phase: Verifies that there are no unmatched KT or CT.
function void aes_sb::check_phase(uvm_phase phase);
	super.check_phase(phase);

	if (exp_q.size() != 0) begin
		`uvm_error("AES_SB", "Unmatched pt remains in aes_sb at end of simulation")
	end
endfunction

// final_phase: Cleans up the C model.
function void aes_sb::final_phase(uvm_phase phase);
	super.final_phase(phase);

	if (KEYLEN == 128) begin
		DPI_Decrypt128_terminate(aes_reference);
	end else if (KEYLEN == 192) begin
		DPI_Decrypt192_terminate(aes_reference);
	end else if (KEYLEN == 256) begin
		DPI_Decrypt256_terminate(aes_reference);
	end else begin
		`uvm_fatal("AES_SB", "Invalid KEYLEN parameterization")
	end
endfunction

// clear: Clears the scoreboard (used during reset test)
function void aes_sb::clear();
	exp_q.delete();
	pending_cnt = 0;
	kt          = '0;
	kt_prev     = '0;
	kt_time     = 0;
endfunction

task aes_sb::wait_for_done();
	wait (pending_cnt == 0);
endtask

// write_ct: Write handler for the ct analysis port.
// Must only be called on a clock edge.
function void aes_sb::write_ct(txt_item_t item);
	kt_t kt_in_use;

	// Use the old keytext if the key was updated this cycle
	if ($time == kt_time) begin
		kt_in_use = kt_prev;
	end else begin
		kt_in_use = kt;
	end

	exp_q.push_back(predict_pt(item.data, kt_in_use));
	pending_cnt++;
endfunction

// write_kt: Write handler for the kt analysis port.
// Must only be called on a clock edge.
function void aes_sb::write_kt(key_item_t item);
	if ($time == kt_time) begin
		`uvm_fatal("AES_SB", "Multiple events on kt analysis port observed in one cycle")
	end

	kt_prev = kt;
	kt_time = $time;
	kt      = item.data;
endfunction

// write_pt: Write handler for the pt analysis port.
function void aes_sb::write_pt(txt_item_t item);
	pt_t pt;

	if (exp_q.size() == 0) begin
		`uvm_error("AES_SB", "Unexpected plaintext detected on pt interface")
		return;
	end

	pt = exp_q.pop_front();
	pending_cnt--;

	if (pt != item.data) begin
		`uvm_error("AES_SB", $sformatf(
			"Missmatch in plaintext output: act_pt=0x%0h exp_pt=0x%0h", item.data, pt
		))
	end
endfunction

function aes_env_pkg::pt_t aes_sb::predict_pt(ct_t ct, kt_t kt);
	byte unsigned c_bytes [0:(128/8)-1];
	byte unsigned p_bytes [0:(128/8)-1];

	{>>{c_bytes}} = ct;

	if (KEYLEN == 128) begin
		byte unsigned k_bytes [0:(128/8)-1];
		{>>{k_bytes}} = 128'(kt);
		DPI_Decrypt128(aes_reference, c_bytes, k_bytes, p_bytes);
	end else if (KEYLEN == 192) begin
		byte unsigned k_bytes [0:(192/8)-1];
		{>>{k_bytes}} = 192'(kt);
		DPI_Decrypt192(aes_reference, c_bytes, k_bytes, p_bytes);
	end else if (KEYLEN == 256) begin
		byte unsigned k_bytes [0:(256/8)-1];
		{>>{k_bytes}} = 256'(kt);
		DPI_Decrypt256(aes_reference, c_bytes, k_bytes, p_bytes);
	end else begin
		`uvm_fatal("AES_SB", "Invalid KEYLEN parameterization")
	end

	return {>>{p_bytes}};
endfunction
