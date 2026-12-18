#import "@preview/cetz:0.3.2"

#figure(
  cetz.canvas(length: 0.85cm, {
    import cetz.draw: *

    // Color palette by node type
    let col-prop = (fill: rgb("#e8f1fa"), stroke: rgb("#2b6cb0"))
    let col-guar = (fill: rgb("#e6f7ee"), stroke: rgb("#2f855a"))
    let col-assm = (fill: rgb("#fef3e2"), stroke: rgb("#c05621"))
    let col-lemm = (fill: rgb("#f3e8ff"), stroke: rgb("#6b46c1"))
    let col-eng  = (fill: rgb("#edf2f7"), stroke: rgb("#4a5568"))

    let node(pos, id, label, style) = {
      content(
        pos,
        text(size: 6.5pt, weight: "medium", raw(label)),
        name: id,
        frame: "rect",
        padding: (x: 3.5pt, y: 2.5pt),
        fill: style.fill,
        stroke: 0.7pt + style.stroke,
      )
    }

    let edge(a, b, stroke-style: 0.6pt + luma(70)) = {
      line(a, b, mark: (end: ">", fill: luma(70), scale: 0.5), stroke: stroke-style)
    }

    let group-box(p1, p2, title) = {
      on-layer(-1, {
        rect(p1, p2, radius: 4pt, fill: luma(248), stroke: (paint: luma(190), thickness: 0.6pt, dash: "dashed"))
        content((p1.at(0) + 0.15, p2.at(1) - 0.15), anchor: "north-west", text(size: 7pt, weight: "bold", fill: luma(90), title))
      })
    }

    // =========================================================
    // 1. KEY EXPAND (FPV + DPV)
    // =========================================================
    group-box((-0.6, 8.2), (7.6, 13.8), [Key Expand (FPV & DPV)])

    // FPV Key Expand Properties
    node((0.6, 12.8), "FPV_PK1", "FPV_PK1", col-prop)
    node((2.4, 12.8), "FPV_PK2", "FPV_PK2", col-prop)
    node((4.2, 12.8), "FPV_PK3", "FPV_PK3", col-prop)
    node((6.0, 12.8), "FPV_PK4", "FPV_PK4", col-prop)

    // DPV Key Expand Assumptions
    node((0.6, 11.4), "DPV_AK1", "DPV_AK1", col-assm)
    node((2.4, 11.4), "DPV_AK2", "DPV_AK2", col-assm)
    node((4.2, 11.4), "DPV_AK4", "DPV_AK4", col-assm)
    node((6.0, 11.4), "DPV_AK3", "DPV_AK3", col-assm)

    // DPV Key Expand Engine
    node((3.3, 10.2), "DPV_KE", "DPV: Key Expand", col-eng)

    // DPV Key Expand Lemmas
    node((0.6, 9.0), "DPV_LK1", "DPV_LK1", col-lemm)
    node((2.4, 9.0), "DPV_LK2", "DPV_LK2", col-lemm)
    node((4.2, 9.0), "DPV_LK3", "DPV_LK3", col-lemm)
    node((6.0, 9.0), "DPV_LK4", "DPV_LK4", col-lemm)

    // FPV Key Expand Guarantees
    node((1.8, 7.2), "FPV_GK2", "FPV_GK2", col-guar)
    node((5.6, 7.2), "FPV_GK1", "FPV_GK1", col-guar)

    // Edges: Key Expand
    edge("FPV_PK3.south", "DPV_AK4.north")
    for a in ("DPV_AK1", "DPV_AK2", "DPV_AK3", "DPV_AK4") {
      edge(a + ".south", "DPV_KE.north")
    }
    for l in ("DPV_LK1", "DPV_LK2", "DPV_LK3", "DPV_LK4") {
      edge("DPV_KE.south", l + ".north")
    }
    edge("FPV_PK1.south", "FPV_GK1.north")
    edge("FPV_PK2.south", "FPV_GK1.north")
    edge("DPV_LK4.south", "FPV_GK1.north")

    // Inductive assume-guarantee link: FPV_GK1 -> DPV_AK3
    line(
      "FPV_GK1.east", (7.3, 7.2), (7.3, 11.4), "DPV_AK3.east",
      mark: (end: ">", fill: rgb("#c05621"), scale: 0.5),
      stroke: (paint: rgb("#c05621"), thickness: 0.6pt, dash: "dotted"),
    )

    edge("FPV_PK4.south", "FPV_GK2.north")
    edge("DPV_LK1.south", "FPV_GK2.north")
    edge("DPV_LK2.south", "FPV_GK2.north")

    // =========================================================
    // 2. FPV DECRYPT & KEY SCHEDULE BUFFER
    // =========================================================
    group-box((8.2, 8.2), (17.8, 13.8), [FPV: Decrypt & Key Schedule Buffer])

    // FPV Decrypt Properties
    node((9.2, 12.8), "FPV_PD1", "FPV_PD1", col-prop)
    node((11.0, 12.8), "FPV_PD2", "FPV_PD2", col-prop)
    node((12.8, 12.8), "FPV_PD3", "FPV_PD3", col-prop)
    node((14.6, 12.8), "FPV_PD4", "FPV_PD4", col-prop)
    node((16.4, 12.8), "FPV_PD5", "FPV_PD5", col-prop)

    // FPV Decrypt Guarantees
    node((12.8, 11.2), "FPV_GD1", "FPV_GD1", col-guar)
    node((15.4, 10.0), "FPV_GD2", "FPV_GD2", col-guar)

    // FPV Buffer Properties
    node((9.2, 9.0), "FPV_PB1", "FPV_PB1", col-prop)
    node((11.0, 9.0), "FPV_PB2", "FPV_PB2", col-prop)
    node((12.8, 9.0), "FPV_PB3", "FPV_PB3", col-prop)
    node((14.6, 9.0), "FPV_PB4", "FPV_PB4", col-prop)
    node((16.4, 9.0), "FPV_PB5", "FPV_PB5", col-prop)
    node((16.4, 7.2), "FPV_PB6", "FPV_PB6", col-prop)

    // FPV Buffer Guarantees
    node((11.0, 7.2), "FPV_GB1", "FPV_GB1", col-guar)
    node((13.6, 6.0), "FPV_GB2", "FPV_GB2", col-guar)

    // Edges: FPV Decrypt
    edge("FPV_PD2.south", "FPV_GD1.north")
    edge("FPV_PD3.south", "FPV_GD1.north")
    edge("FPV_PD4.south", "FPV_GD1.north")
    edge("FPV_GD1.south", "FPV_GD2.north")
    edge("FPV_PD5.south", "FPV_GD2.north")

    // Edges: FPV Buffer
    edge("FPV_PB1.south", "FPV_GB1.north")
    edge("FPV_PB2.south", "FPV_GB1.north")
    edge("FPV_PB3.south", "FPV_GB1.north")
    edge("FPV_GB1.south", "FPV_GB2.north")
    edge("FPV_PB5.south", "FPV_GB2.north")
    edge("FPV_PB6.west", "FPV_GB2.east")
    edge("FPV_GD2.south", "FPV_GB2.north")
    line(
      "FPV_GK2.south", (1.8, 6.0), "FPV_GB2.west",
      mark: (end: ">", fill: luma(70), scale: 0.5),
      stroke: 0.6pt + luma(70),
    )

    // =========================================================
    // 3. DPV DECRYPT
    // =========================================================
    group-box((-0.6, 1.4), (11.6, 5.2), [DPV: Decrypt])

    node((0.6, 4.3), "DPV_AD1", "DPV_AD1", col-assm)
    node((2.4, 4.3), "DPV_AD2", "DPV_AD2", col-assm)
    node((4.2, 4.3), "DPV_AD3", "DPV_AD3", col-assm)
    node((6.0, 4.3), "DPV_AD4", "DPV_AD4", col-assm)
    node((7.8, 4.3), "DPV_AD5", "DPV_AD5", col-assm)
    node((9.6, 4.3), "DPV_AD6", "DPV_AD6", col-assm)

    node((5.1, 3.1), "DPV_DEC", "DPV: Decrypt", col-eng)

    node((3.6, 2.0), "DPV_LD1", "DPV_LD1", col-lemm)
    node((6.6, 2.0), "DPV_LD2", "DPV_LD2", col-lemm)

    // Edges into DPV Decrypt Assumptions
    edge("FPV_PD1.south", "DPV_AD3.north")
    edge("FPV_GD1.south", "DPV_AD4.north")
    edge("FPV_GB1.south", "DPV_AD5.north")
    edge("FPV_GB2.south", "DPV_AD6.north")

    for a in ("DPV_AD1", "DPV_AD2", "DPV_AD3", "DPV_AD4", "DPV_AD5", "DPV_AD6") {
      edge(a + ".south", "DPV_DEC.north")
    }
    edge("DPV_DEC.south", "DPV_LD1.north")
    edge("DPV_DEC.south", "DPV_LD2.north")

    // =========================================================
    // 4. FPV TOP
    // =========================================================
    group-box((12.2, 0.2), (17.8, 5.2), [FPV: Top])

    node((13.4, 4.3), "FPV_PT1", "FPV_PT1", col-prop)
    node((15.2, 4.3), "FPV_PT2", "FPV_PT2", col-prop)
    node((13.4, 2.8), "FPV_PT3", "FPV_PT3", col-prop)
    node((15.2, 2.8), "FPV_PT4", "FPV_PT4", col-prop)
    node((13.4, 1.8), "FPV_PT5", "FPV_PT5", col-prop)
    node((15.2, 1.8), "FPV_PT6", "FPV_PT6", col-prop)

    node((16.9, 3.6), "FPV_GT1", "FPV_GT1", col-guar)
    node((16.9, 0.8), "FPV_GT2", "FPV_GT2", col-guar)

    // Edges: FPV Top
    edge("FPV_PT1.east", "FPV_GT1.west")
    edge("FPV_PT2.east", "FPV_GT1.west")
    edge("FPV_PT3.south", "FPV_GT2.north")
    edge("FPV_PT4.south", "FPV_GT2.north")
    edge("FPV_PT5.south", "FPV_GT2.north")
    edge("FPV_PT6.south", "FPV_GT2.north")
    line(
      "DPV_LD2.south", (6.6, 0.8), "FPV_GT2.west",
      mark: (end: ">", fill: luma(70), scale: 0.5),
      stroke: 0.6pt + luma(70),
    )

    // =========================================================
    // LEGEND
    // =========================================================
    node((0.6, 0.5), "L1", "Property", col-prop)
    node((2.6, 0.5), "L2", "Guarantee", col-guar)
    node((4.8, 0.5), "L3", "Assumption", col-assm)
    node((6.8, 0.5), "L4", "Lemma", col-lemm)
    node((8.8, 0.5), "L5", "DPV Proof", col-eng)
  }),
  caption: [Logical dependency graph for the AES decryption core formal verification plan.]
) <fvgraph>
