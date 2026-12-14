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

    for (int i = 0; i < AES_KEY_BYTES; i++)
        K[i] = K_raw[AES_KEY_BYTES - 1 - i];
    for (int i = 0; i < 16; i++)
        C[i] = C_raw[15 - i];

    KeyExpand(K, RoundKeys);
    Decrypt(C, RoundKeys, P, RoundStates);

    for (int r = 0; r < AES_NUM_RKS; r++)
        for (int i = 0; i < 16; i++)
            RK_raw[r][i] = RoundKeys[r * 16 + (15 - i)];

    for (int r = 0; r < AES_NUM_ROUNDS; r++)
        for (int i = 0; i < 16; i++)
            State_raw[r][i] = RoundStates[r * 16 + (15 - i)];

    for (int i = 0; i < 16; i++)
        P_raw[i] = P[15 - i];

    Hector::endCapture();
}
