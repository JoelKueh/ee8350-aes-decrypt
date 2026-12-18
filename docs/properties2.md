
# DPV Properties

## Decrypt

### Goal

- Minimal constraints on initial DUT state (allow history to vary arbitrarily)
- Minimal constraints on DUT inputs (allow future to vary arbitrarily)
- Prove that output matches and DUT returns to initial state (DPV_LD3)
- Proof for one decryption is a proof for all decryption sequences by induction

### Assumptions

DPV_AD1 - Ciphertext is presented on the `ct` interface on some cycle c0
- First-order assumption

DPV_AD2 - `rst` is not asserted for the entire 11-cycle decryption window
- First-order assumption

DPV_AD3 - `klen_sel` is consistent with `AES_MODE`
- FPV_PD1 - Verifies that the DUT is properly configured with `klen_sel`

DPV_AD4 - `decrypt_state` is S0 when not processing ciphertext
- FPV_GD1 - Guarantees that `decrypt_state` is S0 iff Decrypt is idle

DPV_AD5 - `rkey_vld` is high whenever KschBuffer contains a valid key schedule
- FPV_GB1 - Guarantees that `rkey_vld_out` is high iff the buffer holds a complete, valid schedule

DPV_AD6 - The decrypt engine receives the correct key schedule on the rkey interface
- FPV_GB2 - Guarantees that KschBuffer delivers the complete, correct schedule in LIFO order

### Lemmas

DPV_LD1 - `pt_vld` is high LATENCY cycles after `ct` handshake

DPV_LD2 - `pt` output matches the specification

DPV_LD3 - `decrypt_state` is non-S0 during decryption and returns to S0 on completion

## Key Expand

### Goal

- Minimal constraints on initial DUT state (allow history to vary arbitrarily)
- Minimal constraints on DUT inputs (allow future to vary arbitrarily)
- Prove that output matches and DUT returns to initial state (DPV_LK4)
- Proof for one key expansion is a proof for all key expansion sequences by induction

### Assumptions

DPV_AK1 - Keytext is presented on the `kt` interface on some cycle c0
- First-order assumption

DPV_AK2 - `rst` is not asserted for the entire 11-cycle key expansion
- First-order assumption

DPV_AK3 - `keyexp_state` is S0 when not processing keytext
- FPV_GK1 - Guarantees that `keyexp_state` is S0 iff KeyExpand is idle

DPV_AK4 - `Rcon` is `8'h01` when in S0
- FPV_PK3 - Verifies that `Rcon` is `8'h01` when `keyexp_state` is S0

### Lemmas

DPV_LK1 - `rkey_vld` is high on all 11 cycles of the expansion

DPV_LK2 - `rkey` output matches the specification on all 11 cycles of the expansion

DPV_LK3 - `rkey_last` is asserted on the last cycle of the expansion

DPV_LK4 - `keyexp_state` is non-S0 during key expansion and returns to S0 on completion

# FPV Properties

## Top

### Properties

FPV_PT1 - `ct_rdy` is high iff `decrypt_state` is S0 and `rkey_vld` is high

FPV_PT2 - `kt_rdy` is high iff `keyexp_state` is S0 and `decrypt_state` idle or on its last round

FPV_PT3 - `pt_vld` is low after reset

FPV_PT4 - `pt_vld` rises iff decryption is complete

FPV_PT5 - `pt_vld` falls iff handshake is observed on `ct`

FPV_PT6 - `pt` is stable when `pt_vld` is high

### Guarantees

FPV_GT1 - `ct_rdy` and `kt_rdy` reflect module readiness and prevent illegal handshakes
- FPV_PT1 - Verifies that `ct_rdy` is high when it should be and low when it should be
- FPV_PT2 - Verifies that `kt_rdy` is high when it should be and low when it should be

FPV_GT2 - `pt_vld` is high iff `pt` has valid data matching the specification
- FPV_PT3 - Verifies that `pt_vld` is low after reset
- FPV_PT4 - Verifies that `pt_vld` rises only after `pt` becomes valid
- FPV_PT5 - Verifies that `pt_vld` falls immediately when `pt` becomes invalid
- FPV_PT6 - Verifies that `pt` cannot change when `pt_vld` is high
- DPV_LD2 - Verifies that `pt` output matches the specification

## Decrypt

### Properties

FPV_PD1 - `klen_sel` is consistent with `AES_MODE`

FPV_PD2 - `decrypt_state` is S0 when coming out of reset

FPV_PD3 - `decrypt_state` stays S0 until a handshake arrives on CT

FPV_PD4 - `next_rkey` is asserted on all 11 cycles of the decryption

FPV_PD5 - `next_rkey` is low when `decrypt_state` is zero and there is no handshake on CT

### Guarantees

FPV_GD1 - `decrypt_state` is S0 iff decrypt is idle
- FPV_PD2 - Verifies that `decrypt_state` is S0 out of reset
- FPV_PD3 - Verifies that `decrypt_state` does not leave S0 until a ciphertext handshake
- DPV_LD3 - Verifies that `decrypt_state` only returns to S0 when idle

FPV_GD2 - `next_rkey` is asserted for all 11 decryption cycles and low while idle
- FPV_PD4 - Verifies that `next_rkey` is high when it should be
- FPV_PD5 - Verifies that `next_rkey` is low when it should be

## Key Schedule Buffer

### Properties

FPV_PB1 - `rkey_vld_out` is low after reset

FPV_PB2 - `rkey_vld_out` rises iff the buffer is filled and no handshake occurs on kt

FPV_PB3 - `rkey_vld_out` falls iff a handshake occurs on kt

FPV_PB4 - `rkey_vld_out` cannot be dropped after decrypt has started

FPV_PB5 - The key schedule buffer obeys LIFO ordering

FPV_PB6 - The key schedule cannot be overwritten mid-decryption

### Guarantees

FPV_GB1 - `rkey_vld_out` is high iff the buffer holds a complete, valid schedule
- FPV_PB1 - Verifies that `rkey_vld_out` is low after reset.
- FPV_PB2 - Verifies that `rkey_vld_out` only rises when it should.
- FPV_PB3 - Verifies that `rkey_vld_out` only falls when it should.

FPV_GB2 - KschBuffer delivers the complete, correct schedule in LIFO order
- FPV_PB4 - Verifies that `rkey_vld_out` cannot be dropped when decrypt has started
- FPV_PB5 - Verifies that the buffer obeys LIFO ordering
- FPV_PB6 - Verifies that the schedule cannot change mid-decryption
- FPV_GD2 - Verifies that Decrypt requests the round key schedule properly
- FPV_GK2 - Verifies that KeyExpand presents the round key schedule properly

## Key Expand

### Properties

FPV_PK1 - `keyexp_state` is S0 when coming out of reset

FPV_PK2 - `keyexp_state` stays S0 until a handshake arrives on KT

FPV_PK3 - `Rcon` is `8'h01` when `keyexp_state` is S0

FPV_PK4 - `rkey_vld` is low when `keyexp_state` is S0 and there is no handshake on KT

### Guarantees

FPV_GK1 - `keyexp_state` is S0 iff KeyExpand is idle
- FPV_PK1 - Verifies that `keyexp_state` is S0 coming out of reset
- FPV_PK2 - Verifies that `keyexp_state` does not leave S0 until a keytext handshake
- DPV_LK4 - Verifies that `keyexp_state` only returns to S0 when idle

FPV_GK2 - KeyExpand outputs correct round keys and holds `rkey_vld` low when idle
- FPV_PK4 - Verifies that `rkey_vld` cannot corrupt the buffer when idle
- DPV_LK1 - Verifies that `rkey_vld` is high for all 11 expansion cycles
- DPV_LK2 - Verifies that round key output matches the specification
