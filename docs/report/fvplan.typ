#import "@preview/cetz:0.5.3"

// =========================================================
// Shared styles and helpers
// =========================================================
#let col-prop = (fill: rgb("#e8f1fa"), stroke: rgb("#2b6cb0"), dash: none)
#let col-guar = (fill: rgb("#e6f7ee"), stroke: rgb("#2f855a"), dash: none)
#let col-assm = (fill: rgb("#fef3e2"), stroke: rgb("#c05621"), dash: none)
#let col-lemm = (fill: rgb("#f3e8ff"), stroke: rgb("#6b46c1"), dash: none)
#let col-eng  = (fill: rgb("#edf2f7"), stroke: rgb("#4a5568"), dash: none)
#let col-ext  = (fill: rgb("#f7fafc"), stroke: rgb("#718096"), dash: "dashed")

#let draw-node(pos, id, label, style, y-nudge: 0.1pt) = {
  import cetz.draw: content
  content(
    pos,
    rect(
      inset: (x: 6.5pt, y: 2pt),
      radius: 3pt,
      fill: style.fill,
      stroke: (paint: style.stroke, thickness: 0.85pt, dash: style.dash),
      align(
        center + horizon,
        move(
          dy: y-nudge,
          {
            show raw: set text(
              size: 7.5pt,
              weight: "medium",
              top-edge: "ascender",
              bottom-edge: "descender",
            )
            raw(label)
          },
        ),
      ),
    ),
    name: id,
    padding: 0pt,
  )
}

#let draw-edge(a, b, color: luma(85), dash: none) = {
  import cetz.draw: line
  line(
    a, b,
    stroke: (paint: color, thickness: 0.75pt, dash: dash),
  )
}

#let draw-group(p1, p2, title, fill-color: luma(248)) = {
  import cetz.draw: on-layer, rect, content
  on-layer(-1, {
    rect(
      p1, p2,
      radius: 4pt,
      fill: fill-color,
      stroke: (paint: luma(190), thickness: 0.7pt, dash: "dashed"),
    )
    content(
      (p1.at(0) + 0.3, p2.at(1) - 0.25),
      anchor: "north-west",
      text(size: 8pt, weight: "bold", fill: luma(80), title),
    )
  })
}

// =========================================================
// Figure 1: Key Expand (FPV & DPV Assume-Guarantee Loop)
// =========================================================
#figure(
  cetz.canvas(length: 0.60cm, {
    import cetz.draw: *

    draw-group((-5.4, 0.9), (18.8, 12.2), [Key Expand (FPV & DPV)])
    draw-group((-1.8, 3.3), (11.4, 9.6),  [DPV: Key Expand], fill-color: luma(253))

    // Property feeding DPV_AK4
    draw-node((9.6, 10.7), "FPV_PK3", "FPV_PK3", col-prop)

    // DPV Assumptions
    draw-node((0.0, 8.4), "DPV_AK1", "DPV_AK1", col-assm)
    draw-node((3.2, 8.4), "DPV_AK2", "DPV_AK2", col-assm)
    draw-node((6.4, 8.4), "DPV_AK3", "DPV_AK3", col-assm)
    draw-node((9.6, 8.4), "DPV_AK4", "DPV_AK4", col-assm)

    // DPV Engine
    draw-node((4.8, 6.4), "DPV_KE", "DPV: Key Expand", col-eng)

    // DPV Lemmas & surrounding FPV Properties
    draw-node((-3.6, 4.4), "FPV_PK4", "FPV_PK4", col-prop)
    draw-node((0.0,  4.4), "DPV_LK1", "DPV_LK1", col-lemm)
    draw-node((3.2,  4.4), "DPV_LK2", "DPV_LK2", col-lemm)
    draw-node((6.4,  4.4), "DPV_LK3", "DPV_LK3", col-lemm)
    draw-node((9.6,  4.4), "DPV_LK4", "DPV_LK4", col-lemm)
    draw-node((13.2, 4.4), "FPV_PK1", "FPV_PK1", col-prop)
    draw-node((16.4, 4.4), "FPV_PK2", "FPV_PK2", col-prop)

    // FPV Guarantees
    draw-node((0.0,  2.0), "FPV_GK2", "FPV_GK2", col-guar)
    draw-node((13.2, 2.0), "FPV_GK1", "FPV_GK1", col-guar)

    // Edges
    draw-edge("FPV_PK3.south", "DPV_AK4.north")
    for a in ("DPV_AK1", "DPV_AK2", "DPV_AK3", "DPV_AK4") {
      draw-edge(a + ".south", "DPV_KE.north")
    }
    for l in ("DPV_LK1", "DPV_LK2", "DPV_LK3", "DPV_LK4") {
      draw-edge("DPV_KE.south", l + ".north")
    }

    draw-edge("FPV_PK4.south", "FPV_GK2.north")
    draw-edge("DPV_LK1.south", "FPV_GK2.north")
    draw-edge("DPV_LK2.south", "FPV_GK2.north")

    draw-edge("DPV_LK4.south", "FPV_GK1.north")
    draw-edge("FPV_PK1.south", "FPV_GK1.north")
    draw-edge("FPV_PK2.south", "FPV_GK1.north")

    // Inductive assume-guarantee feedback loop: FPV_GK1 -> DPV_AK3
    line(
      "FPV_GK1.east", (18.2, 2.0), (18.2, 11.6), (6.4, 11.6), "DPV_AK3.north",
      stroke: (paint: rgb("#c05621"), thickness: 0.8pt, dash: "dotted"),
    )
  }),
  caption: [Dependency graph for Key Expand (DPV_AK3 and FPV_GK1 implement the induction proof).]
) <fvgraph-keyexp>

// =========================================================
// Figure 2: Decrypt Control & Key Schedule Buffer (FPV)
// =========================================================
#figure(
  cetz.canvas(length: 0.68cm, {
    import cetz.draw: *

    draw-group((-1.8, 3.9),  (14.6, 10.4), [FPV: Decrypt])
    draw-group((-1.8, -3.1), (19.0, 3.4),  [FPV: Key Schedule Buffer])

    // FPV Decrypt Properties
    draw-node((0.0,  9.0), "FPV_PD1", "FPV_PD1", col-prop)
    draw-node((3.2,  9.0), "FPV_PD2", "FPV_PD2", col-prop)
    draw-node((6.4,  9.0), "FPV_PD3", "FPV_PD3", col-prop)
    draw-node((9.6,  9.0), "FPV_PD4", "FPV_PD4", col-prop)
    draw-node((12.8, 9.0), "FPV_PD5", "FPV_PD5", col-prop)

    // FPV Decrypt Guarantees
    draw-node((6.4, 7.0), "FPV_GD1", "FPV_GD1", col-guar)
    draw-node((8.6, 5.0), "FPV_GD2", "FPV_GD2", col-guar)

    // FPV Buffer Properties (gap at x = 8.6 for clean FPV_GD2 -> FPV_GB2 wire)
    draw-node((0.0,  2.0), "FPV_PB1", "FPV_PB1", col-prop)
    draw-node((3.2,  2.0), "FPV_PB2", "FPV_PB2", col-prop)
    draw-node((6.4,  2.0), "FPV_PB3", "FPV_PB3", col-prop)
    draw-node((10.8, 2.0), "FPV_PB5", "FPV_PB5", col-prop)
    draw-node((14.0, 2.0), "FPV_PB6", "FPV_PB6", col-prop)
    draw-node((17.2, 2.0), "FPV_PB4", "FPV_PB4", col-prop)

    // FPV Buffer Guarantees & External Stub
    draw-node((3.2, 0.0),  "FPV_GB1", "FPV_GB1", col-guar)
    draw-node((6.4, 0.0),  "FPV_GK2", "FPV_GK2", col-ext)
    draw-node((8.6, -2.0), "FPV_GB2", "FPV_GB2", col-guar)

    // Edges: FPV Decrypt
    draw-edge("FPV_PD2.south", "FPV_GD1.north")
    draw-edge("FPV_PD3.south", "FPV_GD1.north")
    draw-edge("FPV_PD4.south", "FPV_GD1.north")
    draw-edge("FPV_GD1.south", "FPV_GD2.north")
    draw-edge("FPV_PD5.south", "FPV_GD2.north")

    // Edges: FPV Buffer
    draw-edge("FPV_PB1.south", "FPV_GB1.north")
    draw-edge("FPV_PB2.south", "FPV_GB1.north")
    draw-edge("FPV_PB3.south", "FPV_GB1.north")

    draw-edge("FPV_GB1.south", "FPV_GB2.north")
    draw-edge("FPV_GK2.south", "FPV_GB2.north")
    draw-edge("FPV_GD2.south", "FPV_GB2.north")
    draw-edge("FPV_PB5.south", "FPV_GB2.north")
    draw-edge("FPV_PB6.south", "FPV_GB2.north")
  }),
  caption: [Dependency graph for Decrypt control and the Key Schedule Buffer.]
) <fvgraph-buf>

// =========================================================
// Figure 3: End-to-End Decryption & Top-Level Guarantees
// =========================================================
#figure(
  cetz.canvas(length: 0.68cm, {
    import cetz.draw: *

    draw-group((-1.8, 2.0),  (17.8, 10.4), [DPV: Decrypt])
    draw-group((-1.8, -3.1), (17.8, 1.5),  [FPV: Top])

    // External Stubs from Figures 1 & 2
    draw-node((6.4,  9.0), "EXT_PD1", "FPV_PD1", col-ext)
    draw-node((9.6,  9.0), "EXT_GD1", "FPV_GD1", col-ext)
    draw-node((12.8, 9.0), "EXT_GB1", "FPV_GB1", col-ext)
    draw-node((16.0, 9.0), "EXT_GB2", "FPV_GB2", col-ext)

    // DPV Decrypt Assumptions
    draw-node((0.0,  7.0), "DPV_AD1", "DPV_AD1", col-assm)
    draw-node((3.2,  7.0), "DPV_AD2", "DPV_AD2", col-assm)
    draw-node((6.4,  7.0), "DPV_AD3", "DPV_AD3", col-assm)
    draw-node((9.6,  7.0), "DPV_AD4", "DPV_AD4", col-assm)
    draw-node((12.8, 7.0), "DPV_AD5", "DPV_AD5", col-assm)
    draw-node((16.0, 7.0), "DPV_AD6", "DPV_AD6", col-assm)

    // DPV Decrypt Engine & Lemmas
    draw-node((8.0,  5.0), "DPV_DEC", "DPV: Decrypt", col-eng)
    draw-node((4.8,  3.0), "DPV_LD1", "DPV_LD1", col-lemm)
    draw-node((11.2, 3.0), "DPV_LD2", "DPV_LD2", col-lemm)

    // FPV Top Properties (DPV_LD2 at x = 11.2 drops cleanly between PT4 and PT5)
    draw-node((0.0,  0.2), "FPV_PT1", "FPV_PT1", col-prop)
    draw-node((3.2,  0.2), "FPV_PT2", "FPV_PT2", col-prop)
    draw-node((6.4,  0.2), "FPV_PT3", "FPV_PT3", col-prop)
    draw-node((9.6,  0.2), "FPV_PT4", "FPV_PT4", col-prop)
    draw-node((12.8, 0.2), "FPV_PT5", "FPV_PT5", col-prop)
    draw-node((16.0, 0.2), "FPV_PT6", "FPV_PT6", col-prop)

    // FPV Top Guarantees
    draw-node((1.6,  -2.0), "FPV_GT1", "FPV_GT1", col-guar)
    draw-node((11.2, -2.0), "FPV_GT2", "FPV_GT2", col-guar)

    // Edges: DPV Decrypt
    draw-edge("EXT_PD1.south", "DPV_AD3.north")
    draw-edge("EXT_GD1.south", "DPV_AD4.north")
    draw-edge("EXT_GB1.south", "DPV_AD5.north")
    draw-edge("EXT_GB2.south", "DPV_AD6.north")

    for a in ("DPV_AD1", "DPV_AD2", "DPV_AD3", "DPV_AD4", "DPV_AD5", "DPV_AD6") {
      draw-edge(a + ".south", "DPV_DEC.north")
    }
    draw-edge("DPV_DEC.south", "DPV_LD1.north")
    draw-edge("DPV_DEC.south", "DPV_LD2.north")

    // Edges: FPV Top
    draw-edge("FPV_PT1.south", "FPV_GT1.north")
    draw-edge("FPV_PT2.south", "FPV_GT1.north")
    draw-edge("FPV_PT3.south", "FPV_GT2.north")
    draw-edge("FPV_PT4.south", "FPV_GT2.north")
    draw-edge("FPV_PT5.south", "FPV_GT2.north")
    draw-edge("FPV_PT6.south", "FPV_GT2.north")
    draw-edge("DPV_LD2.south", "FPV_GT2.north")
  }),
  caption: [Dependency graph for end-to-end decryption (DPV Decrypt) and top-level guarantees (FPV Top).]
) <fvgraph-top>
