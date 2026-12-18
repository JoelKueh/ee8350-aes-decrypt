#set page(
  paper: "us-letter",
  margin: 1in,
)

#set text(
  font: "Times New Roman",
  size: 11pt,
)

#set par(justify: true)

#show table: set par(leading: 0.4em, spacing: 0pt)
#show raw: set text(
  font: ("Liberation Mono"),
  size: 8pt,
)

#show raw.where(block: true): it => block(
  fill: rgb("#f6f8fa"),         // GitHub light-gray background
  stroke: 0.5pt + rgb("#d0d7de"), // Subtle border (remove if you prefer borderless)
  inset: 10pt,                  // Inner padding
  radius: 4pt,                  // Rounded corners
  width: 100%,                  // Span full page width
  {
    set par(leading: 0.55em, justify: false)
    align(left, it)
  }
)

// ==========================================
// 1. TITLE PAGE (1 Page)
// ==========================================

#page(numbering: none)[
  #v(2.4in)

  #align(center)[
    #text(20pt)[*EE8350 - AES Decrypt*] \
    *Joel Kuehne \<kuehn348\@umn.edu\>*
  ]

  #pad(x: 0.75in)[
    #h(2em) This report details the verification plan and results for the FPGA AES decryption core from
    OpenCores @docs. This core contains an implementation of the AES decryption algorithm described in
    FIPS-197 @nist_fips197 and is parameterizable for key lengths of 128, 192, and 256 bits. The core is
    verified against a behavioral reference model of the AES core written in MATLAB and against
    selected test vectors from FIPS-197 @nist_fips197, NIST SP800-38A @nist_sp800_38a, and AESAVS @nist_aesavs
    specifications. Functional verification is driven by a single, top-level UVM testbench with a functional,
    reset, and known answer test. The test setup achieves 100% functional coverage of my verification plan.
    Formal verification is centered on the HECTOR Datapath Verification proof engine from Synopsys.
    My formal verification approach achieves 100% coverage of the design, proving equivalence
    between the RTL and my MATLAB specification for all possible input sequences.
  ]
]

#set page(numbering: "1")

// ==========================================
// 1. Verification Plan and UVM Testbench
// ==========================================

= Verification Plan

The OpenCores AES Decryption Core for FPGA is split up into three components. The Key Expander accepts key text on the
"kt" interface and expands it into a series of round keys. The Decryption Engine accepts input ciphertext on the "ct"
interface and decrypts it into plaintext, which is returned on the "pt" interface. The Key Expander and Decryption
Engine communicate through the Key Schedule Buffer, which implements a Last-In-First-Out (LIFO) buffer that holds the
different round keys. The top-level verification priorities for the AES core are as follows:

1. The core must decrypt ciphertext to correct plaintext consistent with the FIPS-197 specification @nist_fips197.
2. The core must obey common interface rules on the ciphertext, keytext, and plaintext interfaces.
3. The core must have a fixed latency that matches the specification.
4. The core must be ready to accept new data whenever it is not processing.

All results are verified against a MATLAB golden model. This model is written using the formal definitions of the AES
decryption algorithm (operations in a Galois field). The model is transpiled by MATLAB Coder to DPI-C for simulation
and HECTOR C++ for datapath verification.

== Functional Verification

Table 1 below contains the detailed functional verification plan for the AES decryption core. Decryption correctness
is determined by comparison with a MATLAB golden model integrated into the environment through DPI-C. A mixture of
assertions and cover properties verify control signaling. Coverage for the environment control signal (`rst`, `ct_vld`,
and `kt_vld`) timing is tracked using saturating counters (0-18) that hold count the number of cycles between `ct`
and `kt` handshakes and control signal assertion.

#let breakable-figure(..args) = {
  show figure: set block(breakable: true)
  figure(..args)
}

#breakable-figure(
  table(
    columns: (2.0em, 8em, 1fr),
    align: horizon + left,
    stroke: luma(185),

    table.cell(rowspan: 2, fill: luma(225))[*ID*],
    table.cell(fill: luma(225))[*Requirement*],
    table.cell(fill: luma(225))[*Description*],
    table.cell(colspan: 2, fill: luma(225))[*Verification*],

    table.cell(fill: luma(242))[*1*], table.cell(colspan: 2, fill: luma(242))[*Configuration*],
    table.cell(rowspan: 2)[1.1], [Key Length],
    [Verify that the DUT supports configuration for 128, 192, and 256-bit keys.],
    table.cell(colspan: 2)[Fully cover all three DUT configurations independently.],

    table.cell(fill: luma(242))[*2*], table.cell(colspan: 2, fill: luma(242))[*Reset*],
    table.cell(rowspan: 4)[2.1], [Synchronous Warm Reset],
    [Verify that DUT state transitions to 0 on reset and any stored key or ciphertext is dropped.],
    table.cell(colspan: 2)[Assert that the expander and decrypt modules return to state 0 after reset.],
    table.cell(colspan: 2)[Verify that transactions before and after reset are processed successfully.],
    table.cell(colspan: 2)[Cover reset assertion across all CT/KT handshake spacings via CRV (0-18 cycles).],

    table.cell(fill: luma(242))[*3*], table.cell(colspan: 2, fill: luma(242))[*Decryption Engine*],
    table.cell(rowspan: 3)[3.1], [X-Propagation],
    [Verify that output signals on the `pt` interface are known when `pt_vld` is asserted.],
    table.cell(colspan: 2)[Assert that `pt` is known when `pt_vld` is asserted.],
    table.cell(colspan: 2)[Assert that control signals `pt_vld` and `ct_rdy` are never unknown.],

    table.cell(rowspan: 3)[3.2], [PT Stability],
    [Verify that `pt` is valid from decryption completion to the next `ct` handshake.],
    table.cell(colspan: 2)[Assert that `pt_vld` cannot fall until a handshake on `ct`.],
    table.cell(colspan: 2)[Assert that `pt` cannot change while `pt_vld` is asserted.],

    table.cell(rowspan: 4)[3.3], [PT Correctness],
    [Verify that plaintext output is consistent with the FIPS-197 specification.],
    table.cell(colspan: 2)[Verify that the plaintext output is consistent with that of the
    behavioral model.],
    table.cell(colspan: 2)[Verify plaintext against vectors from the FIPS-197, NIST SP 800-38A, and AESAVS specifications.],
    table.cell(colspan: 2)[Cover all 256 LUT entries in the InvSbox module with CRV.],

    table.cell(rowspan: 3)[3.4], [CT Back-to-Back],
    [Verify that the DUT supports back-to-back ciphertext assertion.],
    table.cell(colspan: 2)[Cover `ct` counts for burst decryptions with bins for 1, 2-15, and 16 transactions via CRV.],
    table.cell(colspan: 2)[Cover `ct` handshake on the same cycle that `pt_vld` rose.],

    table.cell(rowspan: 2)[3.4], [CT Ready/Valid],
    [Verify that `ct_vld` can be asserted on any cycle.],
    table.cell(colspan: 2)[Cover `ct_vld` assertion across all CT/KT handshake spacings via CRV (0-18 cycles).],

    table.cell(fill: luma(242))[*4*], table.cell(colspan: 2, fill: luma(242))[*Key Schedule Buffer*],
    table.cell(rowspan: 3)[4.1], [X-Propagation],
    [Verify that output signals on the `rkey_decrypt` interface are known.],
    table.cell(colspan: 2)[Assert that `rkey_decrypt` is known when `rkey_vld_decrypt` is asserted.],
    table.cell(colspan: 2)[Assert that `rkey_vld_out` is never unknown.],

    table.cell(rowspan: 2)[4.2], [LIFO Ordering],
    [Verify that round keys are returned on the `rkey_decrypt` interface in the opposite order in
    which they are provided on the `rkey_keyexp` interface.],
    table.cell(colspan: 2)[Assert LIFO ordering between the `rkey_decrypt` and `rkey_keyexp` interfaces.],

    table.cell(rowspan: 2)[4.3], [Overwrite],
    [Verify that data cannot be overwritten while decrypt is in progress.],
    table.cell(colspan: 2)[Assert that buffer data is not modified until the last cycle of the decryption.],

    table.cell(fill: luma(242))[*5*], table.cell(colspan: 2, fill: luma(242))[*Key Expander*],
    table.cell(rowspan: 3)[5.1], [X-Propagation],
    [Verify that output signals on the `rkey_keyexp` interface are known.],
    table.cell(colspan: 2)[Assert that `rkey_keyexp` is known when `rkey_vld_keyexp` is asserted.],
    table.cell(colspan: 2)[Assert that `rkey_keyexp` is known when `rkey_vld_keyexp` is asserted.],

    table.cell(rowspan: 4)[5.2], [Correctness],
    [Verify that the Key Expander correctly implements the AES key expansion algorithm.],
    table.cell(colspan: 2)[Verify that the round key output is consistent with that of the
    behavioral model.],
    table.cell(colspan: 2)[Verify plaintext against vectors from the FIPS-197, NIST SP 800-38A, and AESAVS specifications.],
    table.cell(colspan: 2)[Cover all 256 LUT entries in the Sbox module with CRV.],

    table.cell(rowspan: 2)[3.4], [KT Ready/Valid],
    [Verify that `kt_vld` can be asserted on any cycle.],
    table.cell(colspan: 2)[Cover `kt_vld` assertion across all CT/KT handshake spacings via CRV (0-18 cycles).],
  ),
  caption: [Verification plan for the AES decryption core.]
) <vplan>

One top-level testbench was sufficient to collect all of the coverage for the the vplan in Table 1. The testbench
verifies pin level control signal validity with SVA and coverage modules bound to the DUT. Datapath correctness is
verified by a transaction-level scoreboard which compares observed transactions to a MATLAB golden model connected via
DPI-C. Datapath coverage is tracked by LUT coverage modules bound to the Sbox and InvSbox LUTs in the design. LUT
coverage is disabled during reset iterations to prevent false coverage on transactions that were never verified against
the scoreboard. The complete testbench architecture is in @tb below.

#figure(
  image("images/tb.drawio.png", width: 90%),
  caption: [Block diagram of the testbench architecture.]
) <tb>

Stimulus is modeled as sequences of bursts. Individual ciphertext and keytext sequences are passed to the CT and PT
agents which drive data onto the ready/valid input interfaces. These low-level sequences are bundled into a burst
virtual sequence. Each burst models a single keytext expansion followed by some number of decryptions (including zero).

Three tests were designed to fully cover the verification plan. The functional test targets datapath coverage as well
as ct/kt/pt control signal coverage. The reset test targets reset timing coverage. The known answer test supplements
the datapath coverage from the functional test with known vectors from available specifications. Across all tests,
plaintext output is checked against the MATLAB golden model in the environment scoreboard. The MATLAB model itself is
verified against the same known answer tests used to verify the DUT.

== Formal Verification Plan

The formal verification plan is built around the HECTOR datapath verification engine. This engine verifies the Decrypt
and KeyExpand modules independently through a generic transaction correctness proof. By making the initial state
assumptions minimal and by leaving inputs largely unconstrained, we can formulate a generic proof for the correctness
of any transaction. More specifically, we assume that the DUT starts in S0 and prove that the DUT returns to S0 at the end
of the transaction. Therefore all possible transaction sequences are proven by induction. The datapath verification plan
is in Table 2 below.

#pagebreak()

#breakable-figure(
  table(
    columns: (5.1em, 6.0em, 1fr),
    align: horizon + left,
    stroke: luma(185),

    table.cell(rowspan: 2, fill: luma(225))[*ID*],
    table.cell(fill: luma(225))[*Type*],
    table.cell(fill: luma(225))[*Description*],
    table.cell(colspan: 2, fill: luma(225))[*Justification / Dependencies*],

    table.cell(fill: luma(242))[*1*], table.cell(colspan: 2, fill: luma(242))[*DPV — Decrypt*],
    [DPV\_LD1], [Lemma], [`pt_vld` is high LATENCY cycles after `ct` handshake],
    [DPV\_LD2], [Lemma], [`pt` output matches the specification],

    table.cell(rowspan: 2)[DPV\_AD1], [Assumption],
    [Ciphertext is presented on the `ct` interface on some cycle c0],
    table.cell(colspan: 2)[First-order assumption],

    table.cell(rowspan: 2)[DPV\_AD2], [Assumption],
    [`rst` is not asserted for the entire 11-cycle decryption window],
    table.cell(colspan: 2)[First-order assumption],

    table.cell(rowspan: 2)[DPV\_AD3], [Assumption],
    [`klen_sel` is consistent with `AES_MODE`],
    table.cell(colspan: 2)[FPV\_PD1 - Verifies that the DUT is properly configured with `klen_sel`],

    table.cell(rowspan: 2)[DPV\_AD4], [Assumption],
    [`decrypt_state` is S0 when not processing ciphertext],
    table.cell(colspan: 2)[FPV\_GD1 - Guarantees that `decrypt_state` is S0 iff Decrypt is idle],

    table.cell(rowspan: 2)[DPV\_AD5], [Assumption],
    [`rkey_vld` is high whenever KschBuffer contains a valid key schedule],
    table.cell(colspan: 2)[FPV\_GB1 - Guarantees that `rkey_vld_out` is high iff the buffer holds a valid schedule],

    table.cell(rowspan: 2)[DPV\_AD6], [Assumption],
    [The decrypt engine receives the correct key schedule on the rkey interface],
    table.cell(colspan: 2)[FPV\_GB2 - Guarantees that KschBuffer delivers the correct schedule in LIFO order],

    table.cell(fill: luma(242))[*2*], table.cell(colspan: 2, fill: luma(242))[*DPV — Key Expand*],
    [DPV\_LK1], [Lemma], [`rkey_vld` is high on all 11 cycles of the expansion],
    [DPV\_LK2], [Lemma], [`rkey` output matches the specification on all 11 cycles of the expansion],
    [DPV\_LK3], [Lemma], [`rkey_last` is asserted on the last cycle of the expansion],
    [DPV\_LK4], [Lemma], [`keyexp_state` is non-S0 during expansion and returns to S0 on completion],

    table.cell(rowspan: 2)[DPV\_AK1], [Assumption],
    [Keytext is presented on the `kt` interface on some cycle c0],
    table.cell(colspan: 2)[First-order assumption],

    table.cell(rowspan: 2)[DPV\_AK2], [Assumption],
    [`rst` is not asserted for the entire 11-cycle key expansion],
    table.cell(colspan: 2)[First-order assumption],

    table.cell(rowspan: 2)[DPV\_AK3], [Assumption],
    [`keyexp_state` is S0 when not processing keytext],
    table.cell(colspan: 2)[FPV\_GK1 - Guarantees that `keyexp_state` is S0 iff KeyExpand is idle],

    table.cell(rowspan: 2)[DPV\_AK4], [Assumption],
    [`Rcon` is `8'h01` when in S0],
    table.cell(colspan: 2)[FPV\_PK3 - Verifies that `Rcon` is `8'h01` when `keyexp_state` is S0],
  ),
  caption: [DPV verification plan for the AES decryption core.]
) <fvplan-dpv>

The FPV verification plan supports the datapath verification plan, proving the assumptions on which the datapath
verification relies. The FPV plan is structured into properties (which are verified by VC Formal) and guarantees (bundles
of properties that prove some specific behavior). The top level FPV plan ties together the guarantees, properties, and
lemmas of the different FPV and DPV tests and unifies them into top level guarantees that represent the important
properties of the core. The FPV plan is in Table 3 below. The dependency graphs for the formal verification plan are
in Figures 2, 3, and 4 below. Note in Figure 2 that the circular dependency is due to the return-to-S0
induction proof used for DPV.

#pagebreak()

#breakable-figure(
  table(
    columns: (5.5em, 6.5em, 1fr),
    align: horizon + left,
    stroke: luma(185),

    table.cell(rowspan: 2, fill: luma(225))[*ID*],
    table.cell(fill: luma(225))[*Type*],
    table.cell(fill: luma(225))[*Description*],
    table.cell(colspan: 2, fill: luma(225))[*Justification / Dependencies*],

    table.cell(fill: luma(242))[*1*], table.cell(colspan: 2, fill: luma(242))[*FPV — Top*],
    table.cell(rowspan: 3)[FPV\_GT1], [Guarantee],
    [`ct_rdy` and `kt_rdy` reflect module readiness and prevent illegal handshakes],
    table.cell(colspan: 2)[FPV\_PT1 - Verifies that `ct_rdy` is high when it should be and low when it should be],
    table.cell(colspan: 2)[FPV\_PT2 - Verifies that `kt_rdy` is high when it should be and low when it should be],

    table.cell(rowspan: 6)[FPV\_GT2], [Guarantee],
    [`pt_vld` is high iff `pt` has valid data matching the specification],
    table.cell(colspan: 2)[FPV\_PT3 - Verifies that `pt_vld` is low after reset],
    table.cell(colspan: 2)[FPV\_PT4 - Verifies that `pt_vld` rises only after `pt` becomes valid],
    table.cell(colspan: 2)[FPV\_PT5 - Verifies that `pt_vld` falls immediately when `pt` becomes invalid],
    table.cell(colspan: 2)[FPV\_PT6 - Verifies that `pt` cannot change when `pt_vld` is high],
    table.cell(colspan: 2)[DPV\_LD2 - Verifies that `pt` output matches the specification],

    [FPV\_PT1], [Property], [`ct_rdy` is high iff `decrypt_state` is S0 and `rkey_vld` is high],
    [FPV\_PT2], [Property], [`kt_rdy` is high iff `keyexp_state` is S0 and `decrypt_state` idle or on its last round],
    [FPV\_PT3], [Property], [`pt_vld` is low after reset],
    [FPV\_PT4], [Property], [`pt_vld` rises iff decryption is complete],
    [FPV\_PT5], [Property], [`pt_vld` falls iff handshake is observed on `ct`],
    [FPV\_PT6], [Property], [`pt` is stable when `pt_vld` is high and there is no handshake on `ct`],

    table.cell(fill: luma(242))[*2*], table.cell(colspan: 2, fill: luma(242))[*FPV — Decrypt*],
    table.cell(rowspan: 4)[FPV\_GD1], [Guarantee],
    [`decrypt_state` is S0 iff decrypt is idle],
    table.cell(colspan: 2)[FPV\_PD2 - Verifies that `decrypt_state` is S0 out of reset],
    table.cell(colspan: 2)[FPV\_PD3 - Verifies that `decrypt_state` does not leave S0 until a ciphertext handshake],
    table.cell(colspan: 2)[FPV\_PD4 - Verifies that `decrypt_state` only returns to S0 when idle],

    table.cell(rowspan: 3)[FPV\_GD2], [Guarantee],
    [`next_rkey` is asserted for all 11 decryption cycles and low while idle],
    table.cell(colspan: 2)[FPV\_GD1 - Verifies that `next_rkey` is high when it should be],
    table.cell(colspan: 2)[FPV\_PD5 - Verifies that `next_rkey` is high when it should be],

    [FPV\_PD1], [Property], [`klen_sel` is consistent with `AES_MODE`],
    [FPV\_PD2], [Property], [`decrypt_state` is S0 when coming out of reset],
    [FPV\_PD3], [Property], [`decrypt_state` stays S0 until a handshake arrives on CT],
    [FPV\_PD4], [Property], [`decrypt_state` is non-S0 during decryption and returns to S0 on completion],
    [FPV\_PD5], [Property], [`next_rkey` is low iff `decrypt_state` is zero and there is no handshake on CT],

    table.cell(fill: luma(242))[*3*], table.cell(colspan: 2, fill: luma(242))[*FPV — Key Schedule Buffer*],
    table.cell(rowspan: 4)[FPV\_GB1], [Guarantee],
    [`rkey_vld_out` is high iff the buffer holds a complete, valid schedule],
    table.cell(colspan: 2)[FPV\_PB1 - Verifies that `rkey_vld_out` is low after reset.],
    table.cell(colspan: 2)[FPV\_PB2 - Verifies that `rkey_vld_out` only rises when it should.],
    table.cell(colspan: 2)[FPV\_PB3 - Verifies that `rkey_vld_out` only falls when it should.],

    table.cell(rowspan: 6)[FPV\_GB2], [Guarantee],
    [KschBuffer delivers the complete, correct schedule in LIFO order],
    table.cell(colspan: 2)[FPV\_GB1 - Verifies that `rkey_vld_out` cannot be dropped when decrypt has started],
    table.cell(colspan: 2)[FPV\_PB5 - Verifies that the buffer obeys LIFO ordering],
    table.cell(colspan: 2)[FPV\_PB6 - Verifies that the schedule cannot change mid-decryption],
    table.cell(colspan: 2)[FPV\_GD2 - Verifies that Decrypt requests the round key schedule properly],
    table.cell(colspan: 2)[FPV\_GK2 - Verifies that KeyExpand presents the round key schedule properly],

    [FPV\_PB1], [Property], [`rkey_vld_out` is low after reset],
    [FPV\_PB2], [Property], [`rkey_vld_out` rises iff the buffer is filled and no handshake occurs on kt],
    [FPV\_PB3], [Property], [`rkey_vld_out` falls iff a handshake occurs on kt],
    [FPV\_PB4], [Property], [The key schedule buffer obeys LIFO ordering],
    [FPV\_PB5], [Property], [The key schedule cannot be overwritten mid-decryption],

    table.cell(fill: luma(242))[*4*], table.cell(colspan: 2, fill: luma(242))[*FPV — Key Expand*],
    table.cell(rowspan: 4)[FPV\_GK1], [Guarantee],
    [`keyexp_state` is S0 iff KeyExpand is idle],
    table.cell(colspan: 2)[FPV\_PK1 - Verifies that `keyexp_state` is S0 coming out of reset],
    table.cell(colspan: 2)[FPV\_PK2 - Verifies that `keyexp_state` does not leave S0 until a keytext handshake],
    table.cell(colspan: 2)[DPV\_LK4 - Verifies that `keyexp_state` only returns to S0 when idle],

    table.cell(rowspan: 4)[FPV\_GK2], [Guarantee],
    [KeyExpand outputs correct round keys and holds `rkey_vld` low when idle],
    table.cell(colspan: 2)[FPV\_PK4 - Verifies that `rkey_vld` cannot corrupt the buffer when idle],
    table.cell(colspan: 2)[DPV\_LK1 - Verifies that `rkey_vld` is high for all 11 expansion cycles],
    table.cell(colspan: 2)[DPV\_LK2 - Verifies that round key output matches the specification],

    [FPV\_PK1], [Property], [`keyexp_state` is S0 when coming out of reset],
    [FPV\_PK2], [Property], [`keyexp_state` stays S0 until a handshake arrives on KT],
    [FPV\_PK3], [Property], [`Rcon` is `8'h01` when `keyexp_state` is S0],
    [FPV\_PK4], [Property], [`rkey_vld` is high iff there is a handshake on KT or `keyexp_state` is not S0],
  ),
  caption: [FPV verification plan for the AES decryption core.]
) <fvplan-fpv>

#include "fvplan.typ"

#pagebreak()

= Verification Results

Verification revealed two different bugs in the DUT. Input timing coverage revealed that the `kt_rdy` signal was not
gated on the state of the decryption model. This was fixed by adding an additional ready gate to the top module as in
@dut-fix. A discrepancy between formal synthesis and simulation revealed an additional DUT bug. The root cause of this
was a simulation race condition caused by the use of the post-increment and post-decrement operators in an `always_ff`
block. Replacing these with non-blocking assignments fixed that error. The modified DUT passes all functional and
formal tests. Every property in the functional and formal plans is covered.

#figure(
```systemverilog
// Key Schedule Buffer Overwrite Bug
// - DUT advertises kt_rdy when decryption engine is busy
// - The key expander module can therefore write to the buffer while the DUT is waiting.
// - ct handshake is blocked by combinational path from kt_vld to rkey_vld_decrypt to ct_rdy
// - kt handshake is not blocked by decrypt state at all.
wire dec_kt_allow  = decrypt_u.decrypt_state[0] == 1'b1 || decrypt_u.last_round;
wire keyexp_kt_vld = kt_vld && dec_kt_allow;
wire keyexp_kt_rdy;
assign kt_rdy = keyexp_kt_rdy && dec_kt_allow;
```,
  caption: [KT ready gate added to the DUT top module.]
) <dut-fix>

== Functional Verification

All three DUT parameterizations pass the three tests (`aes_func_test`, `aes_reset_test`, and `aes_kat_test`). The
functional test verifies 1000 bursts (around 8000 individual decryptions) and is able to achieve full coverage of the
Sbox LUTs and `ct`/`kt` control signaling in a single run. The reset test verifies 500 reset iterations and achieves
full coverage of `rst` control signaling in a single run. The functional and reset tests alone are sufficient to hit
100% assertion and group coverage. The known answer test does not contribute meaningfully to the coverage, but serves
as additional verification for the correctness of the datapath.

Coverage results were collected independently for each of the the three parameterizations across and were aggregated
across the three tests. The test suite achieved 100% assert and group coverage for each design and achieved very high
line, condition, toggle, and branch coverage. I suspect that the remaining coverage is related to the compile-time
DUT parameterization. Full coverage of all the groups and assertions in the design is enough to fully verify all of
the items on the verification plan. Detailed coverage of the groups and assertions is below in Figures 8 and 9.

#figure(
  image("images/128-cov.png", width: 60%),
  caption: [Coverage summary for the 128-bit parameterization.]
)

#figure(
  image("images/192-cov.png", width: 52%),
  caption: [Coverage summary for the 192-bit parameterization.]
)

#figure(
  image("images/256-cov.png", width: 52%),
  caption: [Coverage summary for the 256-bit parameterization.]
)


The only directed tests were known answer tests from the FIPS-197 @nist_fips197, NIST SP800-38A @nist_sp800_38a, and
AESAVS @nist_aesavs specifications. These vectors were distributed with the core itself. I reused that file for this
verification. The MATLAB golden model was also verified using this vector set, the results are in Listing 2.

#figure(
```
Loaded 18 suites from vectors.tsv

[PASS] FIPS197_128                  [AES-128] (1/1 vectors)
[PASS] ECBDecrypt_128               [AES-128] (4/4 vectors)
[PASS] GFSbox_128                   [AES-128] (7/7 vectors)
[PASS] KeySbox_128                  [AES-128] (21/21 vectors)
[PASS] VarTxt_128                   [AES-128] (128/128 vectors)
[PASS] VarKey_128                   [AES-128] (128/128 vectors)
[PASS] FIPS197_192                  [AES-192] (1/1 vectors)
[PASS] ECBDecrypt_192               [AES-192] (4/4 vectors)
[PASS] GFSbox_192                   [AES-192] (6/6 vectors)
[PASS] KeySbox_192                  [AES-192] (24/24 vectors)
[PASS] VarTxt_192                   [AES-192] (128/128 vectors)
[PASS] VarKey_192                   [AES-192] (192/192 vectors)
[PASS] FIPS197_256                  [AES-256] (1/1 vectors)
[PASS] ECBDecrypt_256               [AES-256] (4/4 vectors)
[PASS] GFSbox_256                   [AES-256] (5/5 vectors)
[PASS] KeySbox_256                  [AES-256] (16/16 vectors)
[PASS] VarTxt_256                   [AES-256] (128/128 vectors)
[PASS] VarKey_256                   [AES-256] (256/256 vectors)

Summary: 18/18 suites passed (1054 total blocks verified)
```,
  caption: [MATLAB Golden model passing result.]
) <golden-pass>

== Formal Verification

All three DUT parameterizations pass the Decrypt and KeyExpand proofs. Cutpoints were added to the internal round
states to speed up the decryption datapath proof. A complete DPV proof for a single transaction (control signals fixed)
with arbitrary payload took just under an hour to complete. After splitting the proof to verify Decrypt and KeyExpand
individually, relaxing the initial state constraints, and inserting the cutpoints, the total time to prove the Decrypt
and KeyExpand datapath was reduced to around 2 minutes. The 192 and 256-bit DUT also passed datapath verification, but
the results are not listed here. Results of DPV for the 128-bit parameterization can be found in Table 4 below.

All three DUT parameterizations also pass full FPV verification. As I had hoped, the properties were simple enough that
VCF was able to prove them without bound. LIFO ordering was the hardest property to prove by far. It took almost 15
minutes to perform that proof for the 256-bit parameterization. The results of the FPV verification for the 128-bit
parameterization are below. Note that the uncoverable and vacuous properties are all related to reset, which is
constrained to 0 during FPV. Results of FPV for the 128-bit parameterization can be found in Table 4 below.

#breakable-figure(
  table(
    columns: (5.5em, 6.5em, 1fr),
    align: horizon + left,
    stroke: luma(185),

    table.cell(fill: luma(225))[*Type*],
    table.cell(fill: luma(225))[*Status*],
    table.cell(fill: luma(225))[*Name*],

    // -------------------------------------------------------------------------
    table.cell(fill: luma(242))[*1*],
    table.cell(colspan: 2, fill: luma(242))[*DPV — Decrypt*],

    [Lemma], [Success], [`eq_state_0`..`9`],
    [Lemma], [Success], [`ct_hs`],
    [Lemma], [Success], [`next_rkey_1`..`11`],
    [Lemma], [Success], [`pt_valid`],
    [Lemma], [Success], [`pt_eq`],
    [Lemma], [Success], [`active_state_1`..`10`],
    [Lemma], [Success], [`ret_idle`],

    // -------------------------------------------------------------------------
    table.cell(fill: luma(242))[*2*],
    table.cell(colspan: 2, fill: luma(242))[*DPV — KeyExpand*],

    [Lemma], [Success], [`kt_hs`],
    [Lemma], [Success], [`rkey_vld_0`..`10`],
    [Lemma], [Success], [`rkey_eq_0`..`10`],
    [Lemma], [Success], [`rkey_last`],
    [Lemma], [Success], [`active_state_1`..`10`],
    [Lemma], [Success], [`ret_idle`],
    [Lemma], [Success], [`ret_rcon`],

    // -------------------------------------------------------------------------
    table.cell(fill: luma(242))[*3*],
    table.cell(colspan: 2, fill: luma(242))[*FPV — Top & Constraints*],

    [Assertion], [Proven], [`a_p_aes_ct_rdy`],
    [Assertion], [Proven], [`a_p_aes_kt_rdy`],
    [Assertion], [Proven], [`a_p_aes_pt_stable`],
    [Assertion], [Proven], [`a_p_aes_pt_vld`],
    [Cover], [Covered], [`c_p_aes_pt_stable`],
    [Constraint], [Constrained], [`constant_36` (`rst == 0`)],

    // -------------------------------------------------------------------------
    table.cell(fill: luma(242))[*4*],
    table.cell(colspan: 2, fill: luma(242))[*FPV — Decrypt*],

    [Assertion], [Proven], [`a_p_decrypt_klen_sel`],
    [Assertion], [Proven], [`a_p_decrypt_last_round`],
    [Assertion], [Proven], [`a_p_decrypt_next_rkey_active`],
    [Assertion], [Vacuous], [`a_p_decrypt_reset_s0`],
    [Assertion], [Proven], [`a_p_decrypt_s0_active`],
    [Assertion], [Proven], [`a_p_decrypt_s0_idle`],
    [Assertion], [Proven], [`a_p_decrypt_state_one_hot`],
    [Cover], [Covered], [`c_p_decrypt_klen_sel`],
    [Cover], [Covered], [`c_p_decrypt_last_round`],
    [Cover], [Covered], [`c_p_decrypt_next_rkey_active`],
    [Cover], [Uncoverable], [`c_p_decrypt_reset_s0`],
    [Cover], [Covered], [`c_p_decrypt_s0_active`],
    [Cover], [Covered], [`c_p_decrypt_s0_idle`],
    [Cover], [Covered], [`c_p_decrypt_state_one_hot`],

    // -------------------------------------------------------------------------
    table.cell(fill: luma(242))[*5*],
    table.cell(colspan: 2, fill: luma(242))[*FPV — Key Schedule Buffer*],

    [Assertion], [Proven], [`a_p_ksch_buffer_lifo`],
    [Assertion], [Proven], [`a_p_ksch_buffer_no_overwrite`],
    [Assertion], [Proven], [`a_p_ksch_buffer_vld`],
    [Cover], [Covered], [`c_ksch_buffer_back_to_back`],
    [Cover], [Covered], [`c_ksch_buffer_drained`],
    [Cover], [Covered], [`c_ksch_buffer_filled`],
    [Cover], [Covered], [`c_p_ksch_buffer_no_overwrite`],
    [Cover], [Covered], [`c_p_ksch_buffer_read_wrap`],
    [Cover], [Covered], [`c_p_ksch_buffer_write_wrap`],

    // -------------------------------------------------------------------------
    table.cell(fill: luma(242))[*6*],
    table.cell(colspan: 2, fill: luma(242))[*FPV — KeyExpand*],

    [Assertion], [Proven], [`a_p_keyexp_rcon`],
    [Assertion], [Vacuous], [`a_p_keyexp_reset`],
    [Assertion], [Proven], [`a_p_keyexp_rkey_vld`],
    [Assertion], [Proven], [`a_p_keyexp_s0_stability`],
    [Cover], [Covered], [`c_p_keyexp_rcon`],
    [Cover], [Uncoverable], [`c_p_keyexp_reset`],
    [Cover], [Covered], [`c_p_keyexp_rkey_vld`],
    [Cover], [Covered], [`c_p_keyexp_s0_stability`],
  ),
  caption: [DPV and FPV verification results summary for the 128-bit parameterization of the DUT.]
) <fv-results-128>

Assuming the accuracy of my formal verification plan and the correctness of the implementation of the properties and
lemmas therein, these results achieve full coverage of the design. The chain of FPV and DPV proof is able to build the
top level guarantees of device function (plaintext correctness and control signaling correctness) using only assumptions
about reset and the presence of ciphertext and keytext.

= Conclusions

In this project, I successfully verified the OpenCores AES Decryption Core for FPGA. In functional verification, a UVM
testbench was integrated with a DPI-C transpilation of a MATLAB model of the decryption algorithm. The tests used
included a functional test to stress the datapath and control signaling, a reset test to stress reset timing, and a
known answer test to supplement the datapath verification done by the functional test. In formal verification, the
MATLAB model was transpiled to HECTOR C++. The RTL implementation of the Decrypt and KeyExpand modules were proven
proven equivalent to the MATLAB specification independently. This proof was carefully crafted to cover all possible
decryption sequences by induction. The top-level signaling properties of the core were proven along with the assumptions
used in DPV through FPV. All formal properties were proven without bounds.  Functional and formal methods both
independently achieved 100% coverage of their respective plans.

There were many challenges that I had to overcome to get the project to this state. I learned a lot about proper UVM
testbench structure as well as about tooling that I was previously unfamiliar with (such as VC Formal, HECTOR, and
MATLAB Coder). In UVM, the implementation of the reset test was particularly challenging. It was difficult to wire in
the machinery to clear the scoreboard and restart the agents when reset was asserted. Formal verification was
particularly difficult simply because I knew little about the available tooling before starting this project. The most
difficult part of all would have to be writing the formal verification plan. Even for a simple module like this,
breaking complex guarantees into groups of formal, pin-level properties is remarkably difficult. I revised my formal
verification plan multiple times to strengthen properties that I once thought were sufficient. Even now, it wouldn't
surprise me if there are minor logical errors in my formal plan.

Overall, I am very happy with the setup that I used. Somewhat surprisingly, transpiling MATLAB to DPI-C and HECTOR C++
was relatively painless. I was particularly impressed with the way that MATLAB Coder could automatically flatten my
formal implementation of the S-box and inverse S-box transform into LUTs for efficiency. I was also really impressed
the capability of the HECTOR datapath verification engine. If I were to do this project over again, there is not much
that I would change. I would likely refine the coverage models in my verification plan and their implementation in UVM.
I would also try to find a better way to keep track of the properties in my formal verification plan. As the complexity
of the formal plan grew, it became increasingly difficult to wrap my head around the whole.

#pagebreak()

#bibliography("works.bib", title: "References")

#pagebreak()

= AI Disclosure

I used AI (specifically Gemini 4 Neon) during the development of this project. The use of AI was intended to supplement
my learning. To the best of my knowledge, the following is a complete list of all of the ways in which I used AI:

1. Direct Generation - A very small amount of code was directly generated by AI.
  - Makefile - AI generated substantial portions of my Makefile. Much of the file is mine, but some of the targets in
    the FPV, VCS, and VL groups were generated by AI. This allowed me to write a much more effective test setup for more
    efficient iteration and debugging.
  - Dependency Graphs - Figures 2, 3, and 4 are CetZ diagrams generated from the formal plan by AI. The content of the
    plan and table was written by me, but AI generated the related figures.
2. Iterative Refinement - Small sections of code were sometimes passed to AI for refinement.
  - Assertions - In some cases, I used AI to help refine my assertions. This included asking AI to suggest alternative
    syntaxes to make the property more readable.
  - DPV/FPV Scripts - Sections of the DPV and FPV run scripts were refined by AI. This was particularly helpful when
    I was trying to figure out how to wire up the cutpoints.
3. Review / Static Analysis - I used AI to review some of my code and verification plan.
  - Formal verification plan - Prompting AI is what got me to use the "Guarantee" structure that I used for my plan.
    My initial plan went straight from lemmas to properties and was somewhat messy.
  - MATLAB Code - All things considered, I'm not great at writing MATLAB code. I used AI to find a couple errors in my
    implementation that were due to my unfamiliarity with MATLAB syntax.
  - SystemVerilog - I occasionally used AI to resolve obscure compilation/elaboration errors.
  - DPV - AI helped me to resolve some of my errors in the HECTOR TCL script. In particular, it helped me with cutpoint
    wiring. I found that most of HECTOR DPV was intuitive, but wiring up cutpoints was a particular pain point.
4. Knowledge Retrieval - I used a mixture of looking at documentation, looking online, and prompting AI to learn about
   all of the new tools that I used in this project. I also used AI to find some alternative/better architectures that
   improved my UVM environment.
  - Transaction / Timing Model - Prompting AI helped me to figure out how to model delay in the burst sequence
    (ciphertext and keytext is randomized independently, but ciphertext cannot be asserted before keytext).
  - Interfaces - I've long been looking for a good way to integrate a DUT that uses generic port lists into an
    environment that uses interfaces (since even before this class). Prompting AI helped me to find the solution of
    using "wire" instead of "logic" in the interface to resolve multiple driver issues.
  - Reset - Prompting AI helped me to find out about the `sync_accept_on` directive for writing properties with a
    synchronous reset. It also helped me to learn about best practices for architecting my agents and testbench to
    handle synchronous reset.
  - MATLAB - I used AI to learn what features were available to me to write my golden model. I also used AI to figure
    out how to properly configure MATLAB Coder for DPI-C and HECTOR C++ generation.
  - DPV - I used AI to supplement my research into the HECTOR tooling. This helped me to find best practices for setting
    up initial assumptions and wiring cutpoints.

