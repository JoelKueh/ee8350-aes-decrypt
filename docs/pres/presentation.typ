#import "@preview/touying:0.6.1": *
#import themes.metropolis: *
#import "theme.typ": *

#show raw.where(block: true): it => block(
  fill: luma(240),
  inset: 4pt,
  radius: 4pt,
  width: 100%,
  it
)

#show: metropolis-theme.with(
  aspect-ratio: "16-9",
  footer: self => self.info.institution,
  config-page(
    header: self => {
      set align(top)
      block(
        width: 100%,
        fill: umn-maroon,
        inset: (x: 1.5em, y: 0.7em),
        text(fill: white, weight: "semibold", size: 1.1em, utils.display-current-heading(level: 2)),
      )
    },
  ),
  config-info(
    title: [EE8350 Project Report: AES Decryption],
    author: [Joel Kuehne],
    date: datetime.today(),
    institution: [University of Minnesota],
  ),
  config-colors(
    primary: umn-maroon,
    primary-light: umn-maroon.lighten(85%),
    secondary: umn-maroon,
    neutral-lightest: umn-off-white,
    neutral-darkest: umn-dark-gray,
  ),
)

#show strong: set text(fill: umn-dark-gray, weight: "bold")

#title-slide()

== Introduction: AES Decryption Core

#components.side-by-side(
  columns: (1fr, 1.3fr),
  gutter: 1.5em,
  [
    - Three components:
      - Decryption Engine
      - Key Expander
      - Key Schedule Buffer

    - Supports 128, 192, and 256-bit keys

    - Iterative design
  ],
  figure(
    image("./drawio/whole.drawio.png", width: 100%),
    caption: [AES Decryption Core Block Diagram]
  )
)

== Introduction: AES Decryption Math

#figure(
  image("./drawio/decrypt.drawio.png", width: 80%),
  caption: [Decryption Engine Block Diagram]
)

== Verification Plan

#components.side-by-side(
  columns: (1fr, 1.7fr),
  gutter: 1.5em,
  [
- *Parameterization:*
  - 128, 192, and 256-bit configs

- *Verification Approach:*
  - SVA for timing
  - MATLAB Golden Model
  - Functional Coverage

- *Tests:*
  - AESAVS test vectors
  - Random test vectors
  ],
  figure(
  table(
    columns: (1.2fr, 2.0fr),
    align: (left + horizon, left + horizon),
    inset: 0.7em,
    stroke: (_, y) => (
      top: none,
      bottom: if y == 0 { 1.5pt + umn-dark-gray } else { 0.5pt + luma(200) },
    ),
    fill: (_, y) => if y > 0 and calc.even(y) { luma(240) } else { none },

    table.header(
      [*Feature*],
      [*Verification Goals*],
    ),

    [*Configuration*], [
      128 / 192 / 256-bit
    ],
    [*Reset*], [
      Synchronous warm reset \
      Recovery from any state
    ],
    [*Decryption Engine*], [
      Interface Rules \
      InvSubBytes LUT Coverage
    ],
    [*Key Expander*], [
      Interface Rules \
      S-box LUT Coverage
    ],
  ),
  caption: [Verification Goals]
)
)

== Verification Strategy: Testbench Architecture

#figure(
  image("./drawio/tb.drawio.png", width: 60%),
  caption: [AES Testbench Block Diagram]
)

// == Verification: AES Decryption Timing
// 
// #figure(
//   image("./images/timing.png", width: 80%),
//   caption: [AES Decryption Core Timing Diagram]
// )

== Verification Strategy: Assertions

#figure(
  table(
    columns: (10em, 1fr),
    align: (left + horizon, left + horizon),
    inset: 0.7em,
    stroke: (_, y) => (
      top: none,
      bottom: if y == 0 { 1.5pt + umn-dark-gray } else { 0.5pt + luma(200) },
    ),
    fill: (_, y) => if y > 0 and calc.even(y) { luma(240) } else { none },

    table.header(
      [*Category*],
      [*Assertion Details*],
    ),

    [*Interface Rules*], [
      X-Propagation and stability check when valid is asserted \
      Applied to plaintext and round-key interfaces
    ],
    [*Latency*], [
      Keytext to round-key latency \
      Ciphertext to plaintext latency
    ],
    [*Timing*], [
      No simultaneous ciphertext and keytext handshake \
      `pt_vld` held until handshake occurs on ciphertext interface
    ],
  ),
  caption: [Assertions Overview]
)

== Verification Strategy: Coverage

#figure(
  table(
    columns: (13em, 1fr),
    align: (left + horizon, left + horizon),
    inset: 0.7em,
    stroke: (_, y) => (
      top: none,
      bottom: if y == 0 { 1.5pt + umn-dark-gray } else { 0.5pt + luma(200) },
    ),
    fill: (_, y) => if y > 0 and calc.even(y) { luma(240) } else { none },

    table.header(
      [*Category*],
      [*Coverage Goals*],
    ),

    [*InvSubBytes*], [
      Coverpoint on each byte lane of `inv_shiftrows_out` \
      256 explicit value bins cover all entries
    ],
    [*Key Expander S-Box*], [
      Coverpoint on each byte lane of `rot_word_out` \
      256 explicit value bins cover all entries
    ],
    [*Post-Handshake Delay*], [
      Cycle counts (up to 16) after `ct` and `kt` handshakes \
      Sampled on `rst`, `ct_vld`, and `kt_vld`
    ],
    [*Back-to-Back Ciphertext*], [
      Bins for 1, 2–15, and 16 consecutive transactions \
      Crossed with `ct_vld` post-handshake cycle count
    ],
  ),
  caption: [Coverage Overview]
)

== Verification Strategy: Decryption Waveform

#figure(
  image("images/vcs_waveform.png", width: 100%),
  caption: [Example decryption waveform.]
)

== Mathematical Correctness: MATLAB Golden Model

#components.side-by-side(
  columns: (1fr, 0.8fr),
  gutter: 1.5em,
  [
- *MATLAB Coder:*
  - Implemented in MATLAB
  - Transpiled to C for formal verification
  - MATLAB DPI Gen enables VCS integration

- *Abstract Mathematical Model:*
  - Uses matrix definitions of AES
  - Mathematical operations are changed
    to LUTs in translation
  ],
  figure(
    image("./drawio/coder.drawio.png", width: 70%),
    caption: [MATLAB Coder Flow]
  )
)

== Formal Verification: HECTOR

- High-Level Equivalence C to RTL (HECTOR) formal verification engine
- Proves equivalnce between implementation and specification
- Unrolls netlist into abstract dataflow graph

#figure(
  image("./drawio/hector.drawio.png", width: 60%),
  caption: [HECTOR verification engine.]
)

== Formal Verification: HECTOR Counterexample

#figure(
  image("images/hector_waveform.png", width: 100%),
  caption: [HECTOR decryption counterexample waveform.]
)

== Summary

#components.side-by-side(
  columns: (1fr, 1fr),
  gutter: 2em,
  [
*Current Status*
- Testbench architecture implemented
- MATLAB behavioral model implemented
- Basic decryption tests implemented
- HECTOR verification started
  ],
  [
*Remaining Work*
- Functional coverage / SVA integration
- Reset stress test
- Ciphertext / keytext timing stress test
- Traditional formal property verification
- HECTOR optimization
  ]
)
