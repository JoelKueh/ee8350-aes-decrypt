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
  font: ("Courier New", "Courier"),
  size: 10pt,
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
    OpenCores. This core contains an implementation of the AES decryption algorithm described in
    FIPS-197 and is parameterizable for key lengths of 128, 192, and 256 bits. The core is
    verified against a behavioral reference model of the AES core written in MATLAB and against
    selected test vectors from FIPS-197, NIST SP800-38A, and AESAVS specifications. Functional
    verification is driven by a single, top-level UVM testbench with a functional, reset, and
    known answer test. The test setup achieves 100% functional coverage of my verification plan.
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

The OpenCores AES Decryption Core for FPGA is split up tinto three components. The Key Expander accepts key text on the
"kt" interface and expands it into a series of round keys. The Decryption Engine accepts input ciphertext on the "ct"
interface and decrypts it into plaintext, which is returned on the "pt" interface. The Key Expander and Decryption
Engine communicate through the Key Schedule Buffer, which implements a Last-In-First-Out (LIFO) buffer that holds the
different round keys. The top-level verification priorities for the AES core are as follows:

1. The core must decrypt ciphertext to correct plaintext consistent with the FIPS-197 specification.
2. The core must obey common interface rules on the ciphertext, keytext, and plaintext interfaces.
3. The core must have a fixed latency that matches the specification.
4. The core must be ready to accept new data whenever it is not processing.

As a learning excercise, I verified these properties using both functional and formal techniques. Both approaches
cover all design properties independently. I present both approaches individually in the following subsections before
comparing the results in the "Verification Results" section.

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
    table.cell(rowspan: 2)[1.1], [128/192/256-bit Key Length],
    [Verify that the DUT supports compile-time configuration for 128, 192, and 256-bit key
    lengths.],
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
agents which drive data onto the ready/valid input interfaces. These low-level sequences are bundeled into a burst
virtual sequence. Each burst models a single keytext expansion followed by some number of decryptions (including zero).

Three tests were designed to fully cover the verification plan. The functional test targets datapath coverage as well
as ct/kt/pt control signal coverage. The reset test targets reset timing coverage. The known answer test supplements
the datapath coverage from the functional test with known vectors from availiable specifications. Across all tests,
plaintext output is checked against the MATLAB golden model in the environment scoreboard. The MATLAB model itself is
verified against the same known answer tests used to verify the DUT.

== Formal Verification Plan

The formal verification plan is built around the HECTOR datapath verification engine. This engine verifies the Decrypt
and KeyExpand modules independently through a generic transaction correctness proof. By making the initial state
assumptions minimal and by leaving inputs laregely unconstrained, we can formulate a generic proof for the correctness
of any transacion. More specifically we assume that the DUT starts in S0 and prove that the DUT returns to S0 at the end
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

The FPV verfication plan supports the datapath verification plan, proving the assumptions on which the datapath
verification relies. The FPV plan is strucutred into properites (which are verified by VC Formal) and gurantees (bundles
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
was a simulation race condition caused by the use of the postincrement and postdecrement operators in an `always_ff`
block. Replacing these with non-blocking assignments fixed that error. The modified DUT passes all functional and
formal tests. Every property in the function and formal plans is covered.

#figure(
```systemverilog
// JOEL - Fixing Key Schedule Buffer Overwrite Bug
// - DUT advertizes kt_rdy when decryption engine is busy
// - The key expander module can therefore write to the buffer while the DUT is waiting.
// - ct handshake is blocked by combinational path from kt_vld to rkey_vld_decrypt to ct_rdy
// - kt handshake is not blocked by decrypt state at all.
wire dec_kt_allow  = decrypt_u.decrypt_state[0] == 1'b1 || decrypt_u.last_round;
wire keyexp_kt_vld = kt_vld && dec_kt_allow;
wire keyexp_kt_rdy;
assign kt_rdy = keyexp_kt_rdy && dec_kt_allow;
```,
  caption: [test]
) <dut-fix>

== Functional Verification

All three DUT parameterizations pass the three tests (`aes_func_test`, `aes_reset_test`, and `aes_kat_test`). The
functional test verifies 1000 bursts (around 8000 individual decryptions) and is able to achieve full coverage of the
Sbox LUTs and `ct`/`kt` control signalling in a single run. The reset test verifies 500 reset iterations and achieves
full coverage of `rst` control signalling in a single run. The functional and reset tests alone are sufficient to hit
100% assertion and group coverage. The known answer test does not contriute meaningfully to the coverage, but serves
as additional verification for the correctness of the datapath. The coverage summaries for the three parameterizations
are below.

== Formal Verification
