#include "Hector.h"
#include "KeyExpand.h"
#include "Decrypt.h"

#ifndef AES_NUM_ROUNDS
#define AES_NUM_ROUNDS 10
#endif

#define AES_KEY_BYTES   ((AES_NUM_ROUNDS - 6) * 4)
#define AES_NUM_RKS     (AES_NUM_ROUNDS + 1)
#define AES_RK_BYTES    (AES_NUM_RKS * 16)
#define AES_STATE_BYTES (AES_NUM_ROUNDS * 16)

void hector_wrapper()
{
    static const char* rk_names[15] = {
        "RK_0", "RK_1", "RK_2", "RK_3", "RK_4",
        "RK_5", "RK_6", "RK_7", "RK_8", "RK_9",
        "RK_10", "RK_11", "RK_12", "RK_13", "RK_14"
    };
    static const char* state_names[14] = {
        "STATE_0", "STATE_1", "STATE_2", "STATE_3", "STATE_4",
        "STATE_5", "STATE_6", "STATE_7", "STATE_8", "STATE_9",
        "STATE_10", "STATE_11", "STATE_12", "STATE_13"
    };

    unsigned char K_raw[AES_KEY_BYTES];
    unsigned char C_raw[16];
    unsigned char P_raw[16];
    unsigned char RK_raw[AES_NUM_RKS][16];
    unsigned char State_raw[AES_NUM_ROUNDS][16];

    unsigned char K[AES_KEY_BYTES];
    unsigned char C[16];
    unsigned char RoundKeys[AES_RK_BYTES];
    unsigned char RoundStates[AES_STATE_BYTES];
    unsigned char P[16];
    unsigned char cp_rk[16];

    Hector::registerInput("K", K_raw);
    Hector::registerInput("C", C_raw);
    Hector::registerOutput("P", P_raw);

    for (int r = 0; r < AES_NUM_RKS; r++) {
        Hector::registerOutput(rk_names[r], RK_raw[r]);
    }
    for (int r = 0; r < AES_NUM_ROUNDS; r++) {
        Hector::registerOutput(state_names[r], State_raw[r]);
    }

    Hector::beginCapture();

    // Reverse primary inputs from RTL bit/byte order into FIPS-197 order
    for (int i = 0; i < AES_KEY_BYTES; i++)
        K[i] = K_raw[AES_KEY_BYTES - 1 - i];
    for (int i = 0; i < 16; i++)
        C[i] = C_raw[15 - i];

    // 1. Run KeyExpand and capture pre-cut round keys for rk_*_eq lemmas
    KeyExpand(K, RoundKeys);
    for (int r = 0; r < AES_NUM_RKS; r++) {
        for (int i = 0; i < 16; i++) {
            RK_raw[r][i] = RoundKeys[r * 16 + (15 - i)];
        }
    }

    // 2. Cut every round key using the 2-arg overload (literal name + 1D array)
    for (int r = 0; r < AES_NUM_RKS; r++) {
        for (int i = 0; i < 16; i++)
            cp_rk[i] = RK_raw[r][i];

        switch (r) {
            case 0:  Hector::cutpoint("CP_RK_0",  cp_rk); break;
            case 1:  Hector::cutpoint("CP_RK_1",  cp_rk); break;
            case 2:  Hector::cutpoint("CP_RK_2",  cp_rk); break;
            case 3:  Hector::cutpoint("CP_RK_3",  cp_rk); break;
            case 4:  Hector::cutpoint("CP_RK_4",  cp_rk); break;
            case 5:  Hector::cutpoint("CP_RK_5",  cp_rk); break;
            case 6:  Hector::cutpoint("CP_RK_6",  cp_rk); break;
            case 7:  Hector::cutpoint("CP_RK_7",  cp_rk); break;
            case 8:  Hector::cutpoint("CP_RK_8",  cp_rk); break;
            case 9:  Hector::cutpoint("CP_RK_9",  cp_rk); break;
            case 10: Hector::cutpoint("CP_RK_10", cp_rk); break;
            case 11: Hector::cutpoint("CP_RK_11", cp_rk); break;
            case 12: Hector::cutpoint("CP_RK_12", cp_rk); break;
            case 13: Hector::cutpoint("CP_RK_13", cp_rk); break;
            case 14: Hector::cutpoint("CP_RK_14", cp_rk); break;
        }

        for (int i = 0; i < 16; i++)
            RoundKeys[r * 16 + i] = cp_rk[15 - i];
    }

    // 3. Run Decrypt (which cuts CP_STATE_0..9 internally)
    Decrypt(C, RoundKeys, P, RoundStates);

    for (int r = 0; r < AES_NUM_ROUNDS; r++) {
        for (int i = 0; i < 16; i++) {
            State_raw[r][i] = RoundStates[r * 16 + (15 - i)];
        }
    }

    for (int i = 0; i < 16; i++)
        P_raw[i] = P[15 - i];

    Hector::endCapture();
}
