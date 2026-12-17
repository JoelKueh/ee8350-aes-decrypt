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
  top-edge: 0.0em,
  bottom-edge: -0.0em,
)

#show raw.where(block: true): set par(
  leading: 0.15em,
  spacing: 1.3em,
  justify: false,
)

// ==========================================
// 1. TITLE PAGE (1 Page)
// ==========================================

#page(numbering: none)[
  #v(2.4in) // Pushes title block down comfortably on the page

  #align(center)[
    #text(20pt)[*EE8350 - AES Decrypt*] \
    *Joel Kuehne \<kuehn348\@umn.edu\>*
  ]

  #pad(x: 0.75in)[
    #h(2em) This report details the verification plan and results for the FPGA AES Decryption Core from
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

= Functional Verification Plan

= Functional Verification Results

= Formal Verification Plan

= Formal Verification Results
