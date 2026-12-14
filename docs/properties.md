# AES Formal Verification Plan (DPV + FPV)

- **Naming scheme:** `(DPV/FPV)_(A assumption / L lemma)(D Decrypt / K KeyExpand / B Buffer)(N)`
- **Timing parameters:** `DEC_LATENCY` (Decrypt pipeline latency), `KE_LATENCY` (KeyExpand pipeline latency)
- **Inductive anchor:** Internal idle state `S0` (must be self-contained, with no stale control registers or counters)

---

# DPV Setup

- Verifies the datapath in the most generic form at the module level.
- Relies on control-path and state invariants proven in FPV.

## Decrypt Setup

### Assumptions
- **DPV_AD1** — `decrypt_state == S0` on cycle `0`
  - Machine starts in a reachable idle state (verified by `FPV_LD1`, `FPV_LD3`, and `DPV_LD4`).
  - Does not constrain cycle `-1`.
- **DPV_AD2** — `rkey_vld` high on cycles `0` to `DEC_LATENCY - 1`
  - Key Schedule Buffer provides valid round keys on all active cycles (verified by Buffer FPV).
- **DPV_AD3** — `ct_vld` high on cycle `0`
  - Transaction handshake occurs on cycle `0` (`ct_rdy` is implied by `DPV_AD1`, `DPV_AD2`, and `FPV_LD2`).
- **DPV_AD4** — `reset` low on cycles `0` to `DEC_LATENCY`
  - Machine is not reset during an ongoing transaction.

### Lemmas
- **DPV_LD1** — `pt_vld` low on cycles `0` to `DEC_LATENCY - 1`, and high on cycle `DEC_LATENCY`
  - Verifies fixed-latency pipeline and prevents spurious valid assertions.
- **DPV_LD2** — `next_rkey` asserted on cycles `0` to `DEC_LATENCY - 1`
  - Verifies Decrypt advances the key schedule on every active cycle.
- **DPV_LD3** — `pt` matches AES decryption specification on cycle `DEC_LATENCY`
  - Verifies datapath correctness.
- **DPV_LD4** — `decrypt_state == S0` on cycle `DEC_LATENCY`
  - Closes the loop invariant, proving Decrypt returns to the initial idle state.

## Key Expand Setup

### Assumptions
- **DPV_AK1** — `ke_state == S0` on cycle `0`
  - Machine starts in a reachable idle state (verified by `FPV_LK1`, `FPV_LK3`, and `DPV_LK6`).
- **DPV_AK2** — `kt_vld` high on cycle `0`
  - Handshake occurs on cycle `0` (`kt_rdy` is implied by `DPV_AK1` and `FPV_LK2`).
- **DPV_AK3** — `reset` low on cycles `0` to `KE_LATENCY`
  - Machine is not reset during an ongoing key expansion.

### Lemmas
- **DPV_LK1** — `rkey_vld` high on cycles `1` to `KE_LATENCY`
  - Verifies fixed-latency key generation stream.
- **DPV_LK2** — `rkey_last` low on cycles `0` to `KE_LATENCY - 1`, and high on cycle `KE_LATENCY`
  - Verifies end-of-schedule signaling without spurious assertions.
- **DPV_LK3** — `rkey` matches AES key expansion specification on cycles `1` to `KE_LATENCY`
  - Verifies datapath correctness.
- **DPV_LK4** — `ke_state == S0` on cycle `KE_LATENCY`
  - Closes the loop invariant, proving KeyExpand returns to the initial idle state.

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

### `S0` Stability (No Handshake)
- **FPV_AK2** — `ke_state == S0` on `c0`
- **FPV_AK3** — `kt_vld` low on `c0`
- **FPV_AK4** — `reset` low on `c0` and `c1`
- **FPV_LK3** — `ke_state == S0` on `c1`
  - KeyExpand remains in `S0` when idle and no handshake occurs.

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

### Output Stability (`pt_vld` and `pt`)
- **FPV_AD5** — `decrypt_state == S0` and `pt_vld == 1` on `c0`
- **FPV_AD6** — `!(ct_vld && ct_rdy)` on `c0` (no handshake)
- **FPV_AD7** — `reset` low on `c0` and `c1`
- **FPV_LD4** — `pt_vld == 1` and `$stable(pt)` on `c1`
  - Plaintext valid and data remain stable while idle with no new transaction.

## Key Schedule Buffer (TBD)

- **Liveness (`rkey_vld` eventually high):** Prove that after `reset` and a `kt` handshake (`ke_state == S0 && kt_vld && !reset`), `rkey_vld` asserts after `KE_LATENCY` (either directly at system level or compositionally from `DPV_LK1`/`DPV_LK2`).
- **Stability:** Prove `rkey_vld` remains high (and stored keys remain stable) while Decrypt is idle or active, until `reset` or a new key expansion.
- **Reverse-order schedule:** Prove the buffer delivers round keys to Decrypt in reverse order relative to KeyExpand's output.
- **Overwrite hazard:** Define and prove the policy when `kt_vld` asserts during an active decryption.
