
# DPV Properties

## Decrypt

### Goal

- Minimal constraints on initial DUT state (allow history to vary arbitrarily)
- Minimal constraints on DUT inputs (allow future to vary arbitrarily)
- Prove that output matches and DUT returns to initial state (DPV_LD3)
- Proof for one decryption is a proof for all decryption sequences by induction

### Assumptions

DPV_AD1 - Ciphertext is presented on the ct interface on some cycle c0
- First-order assumption

DPV_AD2 - `rst` is not asserted for the entire 11-cycle decryption window
- First-order assumption

DPV_AD3 - `klen_sel` is consistent with `AES_MODE`
- FPV_PD1 - Verifies that the DUT is properly configured with klen_sel

DPV_AD4 - `decrypt_state` is S0 when not processing ciphertext
- FPV_PD2 - Verifies that the DUT is in S0 whenever it comes out of reset
- FPV_PD3 - Verifies that the DUT stays in S0 until a handshake arrives on CT
- DPV_LD3 - Verifies that the DUT returns to S0 whenever it finishes processing ciphertext

DPV_AD5 - `rkey_vld` is high whenever KschBuffer contains a valid key schedule
- FPV_PB1 - Verifies that `rkey_vld` is asserted when the key schedule buffer is filled
- FPV_PB2 - Verifies that `rkey_vld` stays asserted until a handshake arrives on KT
- FPV_PB4 - Verifies that `rkey_vld` is low after reset
- FPV_PB5 - Verifies that `rkey_vld` doesn't go high until a full key schedule is present

DPV_AD6 - The decrypt engine receives the correct key schedule on the rkey interface
- FPV_PD4 - Verifies that the DUT requests round keys properly with `next_rkey`
- FPV_PD5 - Verifies that the DUT cannot corrupt the buffer read pointer when idle
- FPV_PB3 - Verifies that `rkey_vld` cannot be dropped after decrypt has started
- FPV_PB6 - Verifies that the key schedule buffer obeys LIFO ordering
- FPV_PB7 - Verifies that the key schedule cannot be overwritten mid-decryption
- DPV_LK2 - Verifies that the correct key schedule is stored in the buffer

### Lemmas

DPV_LD1 - `pt_vld` is high LATENCY cycles after CT handshake

DPV_LD2 - `pt` output matches the specification

DPV_LD3 - Decrypt must return to idle after the transaction is done

## Key Expand

### Goal

- Minimal constraints on initial DUT state (allow history to vary arbitrarily)
- Minimal constraints on DUT inputs (allow future to vary arbitrarily)
- Prove that output matches and DUT returns to initial state (DPV_LK4)
- Proof for one key expansion is a proof for all key expansion sequences by induction

### Assumptions

DPV_AK1 - Keytext is presented on the kt interface on some cycle c0
- First-order assumption

DPV_AK2 - `rst` is not asserted for the entire 11-cycle key expansion
- First-order assumption

DPV_AK3 - `keyexp_state` is S0 when not processing keytext
- FPV_PK1 - Verifies that the DUT is in S0 whenever it comes out of reset
- FPV_PK2 - Verifies that the DUT stays in S0 until a handshake arrives on KT
- DPV_LK4 - Verifies that the DUT returns to S0 whenever it finishes processing keytext

DPV_AK4 - `Rcon` is `8'h01` when in S0
- FPV_PK3 - Verifies that `Rcon` is `8'h01` when `keyexp_state` is S0

### Lemmas

DPV_LK1 - `rkey_vld` is high on all 11 cycles of the expansion

DPV_LK2 - `rkey` output matches the specification on all 11 cycles of the expansion

DPV_LK3 - `rkey_last` is asserted on the last cycle of the expansion

DPV_LK4 - `keyexp_state` must return to S0 after the expansion is complete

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

## Decrypt

### Properties

FPV_PD1 - `klen_sel` is consistent with `AES_MODE`

FPV_PD2 - `decrypt_state` is S0 when coming out of reset

FPV_PD3 - `decrypt_state` stays S0 until a handshake arrives on CT

FPV_PD4 - `next_rkey` is asserted on all 11 cycles of the decryption

FPV_PD5 - `next_rkey` is low when `decrypt_state` is zero and there is no hanshake on CT

### Guarantees

## Key Schedule Buffer

### Properties

FPV_PB1 - `rkey_vld_out` is low after reset

FPV_PB2 - `rkey_vld_out` rises iff the buffer is filled and no handshake occurs on kt

FPV_PB3 - `rkey_vld_out` falls iff a hanshake occurs on kt

FPV_PB4 - `rkey_vld_out` cannot be dropped after decrypt has started

FPV_PB5 - The key schedule buffer obeys LIFO ordering

FPV_PB6 - The key schedule cannot be overwritten mid-decryption

### Guarantees

## Key Expand

### Properties

FPV_PK1 - `keyexp_state` is S0 when coming out of reset

FPV_PK2 - `keyexp_state` stays S0 until a handshake arrives on KT

FPV_PK3 - `Rcon` is `8'h01` when `keyexp_state` is S0

FPV_PK4 - `rkey_vld` is low when `keyexp_state` is zero and there is no handshake on KT

### Guarantees
