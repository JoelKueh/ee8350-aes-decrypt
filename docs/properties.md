
# DPV Setup

- Note naming scheme is (A assumption/L lemma) (D Dectypt/K KeyExpand/B Buffer) (N)
- Verifies the datapath in the most generic form
- Relies on assumptions proven by FPV
- Verified at the module level

## Decrypt Setup

- AD1 - ct_rdy on cycle 0
  - On some arbitrary cycle C, the machine is capable of recieving a transaction
  - Does not constrain cycle C-1
- AD2 - rkey_vld on cycle 0 to LATENCY-1
  - Key schedule buffer has valid rkey text on all cycles
- AD3 - ct_vld on cycle 0
  - On that same arbitrary cycle C, the machine recieves a transaction
  - Loop invariant
  - Does not constraint cycle C-1
- AD4 - reset low from cycle 0 to LATENCY+1
  - The machine must not reset with an ongoing transaction
- LD1 - pt_vld on cycle LATENCY
  - Verify fixed latency pipeline
  - Could be verified in FPV
- LD2 - next_rkey on cycle 0 to LATENCY-1
  - Verify that Decrypt manages the fixed-latency pipeline effectively
  - Could be verified in FPV
- LD3 - pt matches specification on cycle LATENCY
  - Verify datapath
- LD4 - ct_rdy on cycle LATENCY
  - Verifies the loop invariant
  - Guarantee that Decrypt returns to the initial state

## Key Expand Setup

- AK1 - kt_rdy on cycle 0
  - The device is ready for keytext at some point in time
  - Verified by LK1, LK2, and LK6
- AK2 - kt_vld on cycle 0
  - A handshake occurs at some point in time
- LK3 - rkey_vld on cycle 1 to LATENCY
  - Verify fixed latency pipeline
  - Could be verified in FPV
- LK4 - rkey_last on cycle LATENCY
  - Verify fixed latency pipeline
  - Could be verified in FPV
- LK5 - rkey matches specification on cycles 1 to LATENCY
  - Verify datapath
- LK6 - kt_rdy on cycle LATENCY
  - Verify return to ready after transaction

# FPV Setup

- Verifies the assumptions that are used in DPV
- Verified at the system level

## Key Expand

### kt_rdy after reset assertion

- AK1 - reset on c0, lifted on c1
  - Between c0 and c1, reset is lifted
- LK1 - kt_rdy on c1
  - kt_rdy is high the cycle after reset

### kt_rdy stable when no handshake

- AK2 - kt_rdy on c0
  - Verified by LK1 and LK6
- AK3 - kt_vld low on c0
  - Assumption that there is no handshake
- LK2 - kt_rdy on c1
  - kt_rdy stays high when kt_vld is low

## Key Schedule Buffer

### WHAT DO I PUT HERE?

- I need to verify proper behavior of rkey_rdy for AD4 and AD2
- I need to verify proper input/output schedule for AES Decrypt (order reversed keys)

## Decrypt

### ct_rdy eventully

- AD1 - kt_rdy on c0
  - The key expand module is ready for keytext at some point in time
  - Verifiefied by LK1, LK2, and LK6
- AD2 - kt_vld on c0
  - A handshake happens on the kt interface.
- LD1 - ct_rdy on cycle LATENCY
  - ct_rdy is eventually high

### ct_rdy stability

- AD3 - ct_rdy on c0
  - Verified by LD1 and 
- AD4 - rkey_rdy on c0
  - ?????????? - This 
- AD5 - ct_vld low on c0
  - Assumption that there is no handshake
- LD2 - ct_rdy on c1
  - ct_rdy stays high when ct_vld is low and rkey_rdy is high

