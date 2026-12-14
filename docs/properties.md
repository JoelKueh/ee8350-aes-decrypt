# AES Formal Verification Plan (DPV + FPV)

- **Naming scheme:** `(DPV/FPV)_(A assumption / L lemma)(D Decrypt / K KeyExpand / B Buffer)(N)`
- **Cycle convention:** cycle `0` is the handshake cycle of the transaction under proof — the cycle the DUT accepts `ct` (Decrypt) or `kt` (KeyExpand). All latencies are counted from there.
- **Revision 2026-12-14:** cross-checked every property against `src/hdl/`. Changes: fixed `DPV_LK4` off-by-one; added `DPV_AD5` (fresh-start anchor) and `FPV_AB9` (no back-to-back fill); revised `FPV_AB2`, `FPV_AB5`, and `FPV_LB3` assumptions; rewrote the Overwrite Hazard section as a known DUT bug with the required `kt_rdy` gate (`FPV_LB6`/`FPV_LB7`); removed dangling `DPV_LK6` reference; added parameter and signal-mapping tables.

## Timing parameters

Per key size — `klen_sel` is hardwired in the `aes_decrypt128/192/256` tops (`2'b00`/`2'b01`/`2'b10`; `2'b11` is invalid):

| | 128 | 192 | 256 |
|---|---|---|---|
| `DEC_LATENCY` — handshake → `pt_vld` high and `decrypt_state == S0` | 11 | 13 | 15 |
| `KE_LATENCY` — cycle `rkey_last` is high | 10 | 12 | 14 |
| `NUM_RKEYS` — round keys per completed fill | 11 | 13 | 15 |
| KschBuffer `nr` — round count; address counters wrap at `nr` | 10 | 12 | 14 |

`NUM_RKEYS = KE_LATENCY + 1 = nr + 1`. The buffer RAM is 16 entries deep, which fits all key sizes.

## Inductive anchors

- **Decrypt —** `decrypt_state == S0` alone is **not** self-contained: `(S0, pt_vld == 1)` is a reachable, legal idle state (the state Decrypt leaves the machine in after completing a transaction; `pt_vld_reg` is a register independent of `decrypt_state`). The anchor must additionally include `pt_vld == 0` — see `DPV_AD5`.
- **KeyExpand —** `keyexp_state == S0` is self-contained given the invariant `S0 => Rcon == 8'h01` (restored on reset and on the final state; the 256-bit `Rcon_1` shadow is reloaded on the state-0 edge before first use). Prove as `FPV_LK4`. Stale `w0..w7` are harmless: state 0 takes `kt` directly.
- **Buffer —** post-reset only (`first_rkey_vld_in == 0`); the "buffer valid" state is reachable only after a completed fill (`FPV_LB1`, `FPV_LB2`).

## Signal mapping (plan name -> RTL name)

| Plan | RTL (`src/hdl/`) |
|---|---|
| `reset` | `rst` (all modules) |
| `ke_state` | `keyexp_state` — 4-bit binary, `S0 == 4'd0`; values 13–15 unreachable from reset |
| `decrypt_state` | `decrypt_state` — 15-bit one-hot, `S0 == 15'h0001` |
| `ke_rkey_vld`, `ke_rkey` | `rkey_vld`, `rkey` (KeyExpand outputs; `rkey_vld_in`, `rkey_in` on the buffer side) |
| `ke_rkey_last` | `rkey_last` — **unconnected at all three tops**; reference hierarchically or run the buffer FPV at the KeyExpand<->KschBuffer boundary |
| `buf_rkey_vld`, `buf_rkey` | `rkey_vld_out`, `rkey_out` |
| `NUM_RKEYS` | `nr + 1`, with `nr` = 10/12/14 per key size |

---

# DPV Setup

- Verifies the datapath in the most generic form at the module level.
- Relies on control-path and state invariants proven in FPV.

## Decrypt Setup

### Assumptions
- **DPV_AD1** — `decrypt_state == S0` on cycle `0`
  - Machine starts in a reachable idle state (verified by `FPV_LD1`, `FPV_LD3`, and `DPV_LD4`).
  - Does not constrain cycle `-1`. Does not constrain `pt_vld` either — see `DPV_AD5`.
- **DPV_AD2** — `rkey_vld` high on cycles `0` to `DEC_LATENCY - 1`
  - Key Schedule Buffer provides valid round keys on all active cycles (verified by Buffer FPV).
  - At module level this is an assumption; at system level it is discharged by the DUT's `kt_rdy` gate (see `FPV_LB6`/`FPV_LB7`).
- **DPV_AD3** — `ct_vld` high on cycle `0`
  - Transaction handshake occurs on cycle `0` (`ct_rdy` is implied by `DPV_AD1`, `DPV_AD2`, and `FPV_LD2`).
- **DPV_AD4** — `reset` low on cycles `0` to `DEC_LATENCY`
  - Machine is not reset during an ongoing transaction.
- **DPV_AD5** — `pt_vld` low on cycle `0`
  - Fresh-start anchor. Without it, `DPV_LD1` is false from the post-decrypt idle `(S0, pt_vld == 1)`, which is reachable and legal.

### Lemmas
- **DPV_LD1** — `pt_vld` low on cycles `0` to `DEC_LATENCY - 1`, and high on cycle `DEC_LATENCY`
  - Verifies fixed-latency pipeline and prevents spurious valid assertions. Requires `DPV_AD5`.
- **DPV_LD2** — `next_rkey` asserted on cycles `0` to `DEC_LATENCY - 1`
  - Verifies Decrypt advances the key schedule on every active cycle.
  - RTL: `next_rkey = ~decrypt_state[0] | (ct_vld & rkey_vld)` — high from the handshake cycle through `last_round`.
- **DPV_LD3** — `pt` matches AES decryption specification on cycle `DEC_LATENCY`
  - Verifies datapath correctness (golden model; e.g. `src/model/` + `vectors.tsv`).
- **DPV_LD4** — `decrypt_state == S0` on cycle `DEC_LATENCY`
  - Closes the loop invariant, proving Decrypt returns to the initial idle state.
  - Note: unlike KeyExpand, Decrypt wraps on the *same* edge that asserts `pt_vld` (`last_round`), so S0 and `pt_vld` coincide on cycle `DEC_LATENCY`.

## Key Expand Setup

### Assumptions
- **DPV_AK1** — `ke_state == S0` on cycle `0`
  - Machine starts in a reachable idle state (verified by `FPV_LK1`, `FPV_LK3`, and `DPV_LK4`).
- **DPV_AK2** — `kt_vld` high on cycle `0`
  - Handshake occurs on cycle `0` (`kt_rdy` is implied by `DPV_AK1` and `FPV_LK2`).
- **DPV_AK3** — `reset` low on cycles `0` to `KE_LATENCY + 1`
  - Machine is not reset during an ongoing key expansion.

### Lemmas
- **DPV_LK1** — `rkey_vld` high on cycles `1` to `KE_LATENCY`
  - Verifies fixed-latency key generation stream.
  - Also high on cycle `0`: `rkey_vld = ~keyexp_state_0 | kt_vld`, and `rkey == kt` on the handshake cycle (rk0 is delivered combinationally).
- **DPV_LK2** — `rkey_last` low on cycles `0` to `KE_LATENCY - 1`, and high on cycle `KE_LATENCY`
  - Verifies end-of-schedule signaling without spurious assertions.
- **DPV_LK3** — `rkey` matches AES key expansion specification on cycles `1` to `KE_LATENCY`
  - Verifies datapath correctness.
- **DPV_LK4** — `ke_state == S0` on cycle `KE_LATENCY + 1`
  - Closes the loop invariant, proving KeyExpand returns to the initial idle state.
  - The expander wraps on the edge *after* `rkey_last` is presented (state == last state on `KE_LATENCY`, S0 on `KE_LATENCY + 1`). Do not mirror `DPV_LD4`'s timing here.

---

# FPV Setup

- Verifies the control-path assumptions and state invariants used by DPV.
- Verified at the system level (with datapath math blackboxed if needed).

## Key Expand

### Reset to `S0`
- **FPV_AK1** — `reset` high on `c0`, low on `c1`
- **FPV_LK1** — `ke_state == S0` on `c1`
  - KeyExpand enters `S0` the cycle after reset deasserts.

### `kt_rdy` State Mapping
- **FPV_LK2** — `(ke_state == S0) -> kt_rdy`
  - `kt_rdy` is high whenever KeyExpand is in `S0`.
  - Note: this is the *ungated* behavior. The DUT must additionally gate `kt_rdy` on Decrypt idle — see the Overwrite Hazard section (`FPV_LB6`).

### `S0` Stability (No Handshake)
- **FPV_AK2** — `ke_state == S0` on `c0`
- **FPV_AK3** — `kt_vld` low on `c0`
- **FPV_AK4** — `reset` low on `c0` and `c1`
- **FPV_LK3** — `ke_state == S0` on `c1`
  - KeyExpand remains in `S0` when idle and no handshake occurs.

### Anchor Self-Containment
- **FPV_LK4** — Invariant: `ke_state == S0 => Rcon == 8'h01` (for 256-bit: `Rcon_1` is reloaded on the state-0 edge before first use)
  - Discharges the `DPV_AK1` anchor claim ("no stale control registers"). Stale `w0..w7` are unused in S0.

## Decrypt

### Reset to `S0` and Output Clear
- **FPV_AD1** — `reset` high on `c0`, low on `c1`
- **FPV_LD1** — `decrypt_state == S0` and `pt_vld == 0` on `c1`
  - Decrypt enters `S0` with no valid output after reset.

### `ct_rdy` State Mapping
- **FPV_LD2** — `(decrypt_state == S0 && rkey_vld) -> ct_rdy`
  - `ct_rdy` is high whenever Decrypt is in `S0` and the buffer has valid keys.

### `S0` Stability (No Handshake)
- **FPV_AD2** — `decrypt_state == S0` on `c0`
- **FPV_AD3** — `!(ct_vld && ct_rdy)` on `c0` (no handshake)
- **FPV_AD4** — `reset` low on `c0` and `c1`
- **FPV_LD3** — `decrypt_state == S0` on `c1`
  - Decrypt remains in `S0` when idle and no handshake occurs.
  - Note: the FSM hold condition is `!(rkey_vld & ct_vld)` — equivalent to the port handshake `!(ct_vld && ct_rdy)` only under `decrypt_state == S0`, where `ct_rdy == rkey_vld`. The lemma relies on this equivalence.

### Output Stability (`pt_vld` and `pt`)
- **FPV_AD5** — `decrypt_state == S0` and `pt_vld == 1` on `c0`
- **FPV_AD6** — `!(ct_vld && ct_rdy)` on `c0` (no handshake)
- **FPV_AD7** — `reset` low on `c0` and `c1`
- **FPV_LD4** — `pt_vld == 1` and `$stable(pt)` on `c1`
  - Plaintext valid and data remain stable while idle with no new transaction.
  - Same equivalence note as `FPV_LD3`: the RTL's `pt_vld` clear and `State` hold conditions use `(ct_vld & rkey_vld)`, which equals `(ct_vld && ct_rdy)` only under S0.

## Key Schedule Buffer

### Reset to Empty
- **FPV_AB1** — `reset` high on `c0`, low on `c1`
- **FPV_LB1** — `buf_rkey_vld == 0` on `c1`
  - Buffer does not advertise valid round keys after reset.
  - RTL: `rkey_vld_out = ~rkey_vld_in & first_rkey_vld_in`, and `first_rkey_vld_in` is set only by a valid write.

### Fill Liveness (`buf_rkey_vld` Eventually High)
- **FPV_AB2** — `ke_rkey_vld` high on cycles `0` to `KE_LATENCY`, with `ke_rkey_last` high on `KE_LATENCY` (discharged by `DPV_LK1`, `DPV_LK2`)
  - The first write (`rk0 == kt`) lands on the handshake cycle `0`, not cycle `1` — the fill stream is `NUM_RKEYS = KE_LATENCY + 1` contiguous writes on cycles `0..KE_LATENCY`.
- **FPV_AB3** — `reset` low on cycles `0` to `KE_LATENCY + 1`
- **FPV_AB9** — No back-to-back fill: `ke_rkey_vld` low on cycle `KE_LATENCY + 1`
  - A fill starting on that cycle would hold `rkey_vld_out` low, making `FPV_LB2` false.
- **FPV_LB2** — `buf_rkey_vld == 1` on cycle `KE_LATENCY + 1`
  - Proves a completed key expansion makes the buffer valid for Decrypt.

### Valid Stability (Idle & Active Decrypt — Discharges `DPV_AD2`)
- **FPV_AB4** — `buf_rkey_vld == 1` on `c0`
- **FPV_AB5** — `ke_rkey_vld == 0` on `c0` **and across the entire proof window**, not just `c0` (a fill starting on `c1` would drop `buf_rkey_vld` on `c1`)
- **FPV_AB6** — `reset` low on `c0` and `c1`
- **FPV_LB3** — `buf_rkey_vld == 1` on `c1`, and by induction on every cycle of an active decryption window
  - Holds whether `next_rkey` is `0` (idle) or `1` (active decryption), ensuring `buf_rkey_vld` stays high for all `DEC_LATENCY` cycles.
  - At system level, the DUT's `kt_rdy` gate (`FPV_LB6`) makes the no-fill condition provable, discharging the system-level need for `FPV_AB5`; at buffer level it remains an assumption.

### Reverse-Order Data Integrity (Symbolic Scoreboard)
- **Aux state:** Symbolic constant `k` (`0 <= k < NUM_RKEYS`), write counter `wr_cnt`, read counter `rd_cnt`, and `saved_key` register.
- **FPV_AB7** — Valid `KeyExpand` fill stream followed by a `Decrypt` read sequence (`next_rkey` asserted for `DEC_LATENCY` cycles), with no `reset` and no intervening `ke_rkey_vld`.
- **FPV_LB4** — When `wr_cnt == k && ke_rkey_vld`, capture `saved_key <= ke_rkey`. On the subsequent read where `rd_cnt == (NUM_RKEYS - 1 - k)`, assert `buf_rkey == saved_key`.
  - Proves all round keys are stored without corruption and delivered in exact reverse order.
  - RTL notes: writes count from cycle `0` of the fill (`rk0` on the handshake cycle); the RTL read is asynchronous (`rkey_out = lutram[rd_addr_cnt]`), so `buf_rkey` is valid within the read cycle; counters wrap at `nr`, so `NUM_RKEYS = nr + 1`.

### Read-Pointer Wrap-Around (Multi-Block Reuse)
- **FPV_AB8** — `buf_rkey_vld == 1`, `decrypt_state == S0` on `c0`, followed by `DEC_LATENCY` pulses of `next_rkey`, with `ke_rkey_vld == 0` and `reset == 0`.
- **FPV_LB5** — Read pointer returns to `NUM_RKEYS - 1` on cycle `DEC_LATENCY` (matching `DPV_LD4`).
  - Guarantees a second decryption using the same key starts at the correct final round key.

### Overwrite Hazard (Known DUT Bug — Required Fix)

The current RTL has **no** overwrite interlock: `kt_rdy = keyexp_state_0` only (not gated on decrypt state), and the buffer is single-bank RAM. The RTL also has **no cancel/flush path** — the decrypt FSM has no abort input, and neither `State` nor `pt_vld_reg` has a clear path other than a new transaction handshake. Consequently, a key fill accepted while `decrypt_state != S0` **silently corrupts** the in-flight decryption:

- Counterexample (AES-128): fill #2 handshakes on cycle `d3` of an active decryption. Writes to addresses `0..3` become visible on `d4..d7`; decryption reads addresses `3..0` on `d7..d10` and gets fill #2's keys for its final four rounds. On `d11`, `pt_vld == 1` and `pt` is a K1/K2 mixture. (A fill handshaking on `d10` happens to be clean; the hazard window is strictly `decrypt_state != S0`. A fill after decryption completes is harmless — no in-flight reads.)
- The environment is interface-legal: `kt_rdy` (the DUT's own capability signal) was high when `kt_vld` was asserted. By the ready/valid contract (`rdy` = ability to accept without corrupting in-flight state), invalid output with `pt_vld` asserted is a **DUT bug**, not an environment assumption.
- A "cancel the in-flight decryption" design would also be legal but is a weird choice (it would need flush semantics that do not exist in the RTL) — backpressure is the correct fix.

**Required DUT change:** gate `kt_rdy = keyexp_state_0 && (decrypt_state == S0)`.

- Placement: AND at the top, combining the KeyExpand's `kt_rdy` with the decrypt idle indication. `decrypt_state[0]` is internal to the `decrypt` instance — expose it as a port or probe hierarchically. Applies identically to all three sizes.
- Gate sufficiency:
  - A simultaneous ct+kt handshake on the same cycle is self-blocking: `kt_vld` forces `rkey_vld_in == 1` -> `rkey_vld_out == 0` -> `ct_rdy == 0`, so decryption cannot start that cycle.
  - Any later `kt_vld` is blocked while `decrypt_state != S0`; decryption always reaches S0 within `DEC_LATENCY` cycles, so there is no deadlock (a held `kt_vld` parks KeyExpand in state 0 — standard ready/valid behavior). A permanently high `ct_vld` starves the expander, which is an environment-fairness concern, not a DUT hang.

- **FPV_LB6** — `(decrypt_state != S0) -> !kt_rdy`
  - Fails on the current RTL (demonstrates the bug); passes once the gate is added.
- **FPV_LB7** — Derived system safety: `rkey_vld_in == 0` on every cycle of an active decryption window (handshake through return to S0).
  - Discharges `DPV_AD2` and the system-level need for `FPV_AB5`.

---

# Known DUT Issues and Open Questions

1. **BUG — missing `kt_rdy` gate** (`FPV_LB6`/`FPV_LB7`): a fill accepted during an active decryption silently corrupts the output with `pt_vld` asserted; the RTL has no cancel path, so invalid output is the only possible outcome, and the environment is interface-legal. Fix: gate `kt_rdy` on decrypt idle. See the Overwrite Hazard section for the sufficiency argument.
2. **Open spec question — `pt_vld` deassertion:** the RTL clears `pt_vld_reg` on a new transaction handshake (`ct_vld & rkey_vld`), deasserting an unconsumed `pt_vld`. Decide whether the `pt` interface contract permits this — answers the design-notes question "can valid be deasserted arbitrarily?". Distinct from the overwrite hazard: a fill does **not** touch `pt_vld`.
3. **Verification-setup notes:**
   - Constrain `klen_sel != 2'b11` for module-level DPV/FPV of `KschBuffer`: the `unique case` for `nr` has no `2'b11` branch (latch inference). The tops hardwire valid values.
   - `keyexp_state` values 13–15 are unreachable from reset; `KeyExpand192`'s `mux_rkey` `unique case` covers states 0–12 only.