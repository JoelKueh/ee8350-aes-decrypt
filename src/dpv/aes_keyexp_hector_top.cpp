#include "Hector.h"
#include "KeyExpand.h"

// Set the default AES_MODE to 128
#ifndef AES_MODE
#define AES_MODE 128
#endif

// Set the number of rounds based on AES_MODE
#if   AES_MODE==128
#define AES_NUM_ROUNDS 10
#elif AES_MODE==192
#define AES_NUM_ROUNDS 12
#elif AES_MODE==256
#define AES_NUM_ROUNDS 14
#else
#error "AES_MODE must be defined as 128, 192, or 256"
#endif

// Define sizing based on AES_NUM_ROUNDS
#define AES_KEY_BYTES   ((AES_NUM_ROUNDS - 6) * 4)
#define AES_NUM_RKS     (AES_NUM_ROUNDS + 1)
#define AES_RK_BYTES    (AES_NUM_RKS * 16)
#define AES_STATE_BYTES (AES_NUM_ROUNDS * 16)

void keyexp_hector_wrapper()
{
    static const char* rk_names[15] = {
        "RK_0", "RK_1", "RK_2", "RK_3", "RK_4",
        "RK_5", "RK_6", "RK_7", "RK_8", "RK_9",
        "RK_10", "RK_11", "RK_12", "RK_13", "RK_14"
    };

    // Raw input coming from HECTOR (matches DUT layout)
    unsigned char K_raw[AES_KEY_BYTES];
    unsigned char RK_raw[AES_NUM_RKS][16];

    // Byte-reversed input compatible with the MATLAB model
    unsigned char K[AES_KEY_BYTES];
    unsigned char RoundKeys[AES_RK_BYTES];

    // Register the inputs with HECTOR
    Hector::registerInput("K", K_raw, AES_MODE);
    for (int r = 0; r < AES_NUM_RKS; r++) {
        Hector::registerOutput(rk_names[r], RK_raw[r], 128);
    }

    // This is the start of the specification datapath
    Hector::beginCapture();

    // Reverse primary inputs from RTL bit/byte order into FIPS-197 order
    for (int i = 0; i < AES_KEY_BYTES; i++) {
        K[i] = K_raw[AES_KEY_BYTES - 1 - i];
    }

    // Run the decryption module 
    KeyExpand(K, RoundKeys);

    // Reverse the plaintext from FIPS-197 order to RTL bit/byte order
    for (int i = 0; i < AES_NUM_RKS; i++) {
        for (int j = 0; j < 16; j++) {
            RK_raw[i][j] = RoundKeys[i * 16 + (15 - j)];
        }
    }

    // This is the end of the specification datapath
    Hector::endCapture();
}
