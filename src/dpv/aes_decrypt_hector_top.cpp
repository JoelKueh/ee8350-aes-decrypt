#include "Hector.h"
#include "Decrypt.h"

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

void decrypt_hector_wrapper()
{
    static const char* rk_names[15] = {
        "RK_0", "RK_1", "RK_2", "RK_3", "RK_4",
        "RK_5", "RK_6", "RK_7", "RK_8", "RK_9",
        "RK_10", "RK_11", "RK_12", "RK_13", "RK_14"
    };

    // Raw input coming from HECTOR (matches DUT layout)
    unsigned char C_raw[16];
    unsigned char P_raw[16];
    unsigned char RK_raw[AES_NUM_RKS][16];

    // Byte-reversed input compatible with the MATLAB model
    unsigned char C[16];
    unsigned char RoundKeys[AES_RK_BYTES];
    unsigned char P[16];

    // Register the inputs with HECTOR
    Hector::registerInput("C", C_raw, 128);
    for (int r = 0; r < AES_NUM_RKS; r++) {
        Hector::registerInput(rk_names[r], RK_raw[r], 128);
    }
    Hector::registerOutput("P", P_raw, 128);

    // This is the start of the specification datapath
    Hector::beginCapture();

    // Reverse primary inputs from RTL bit/byte order into FIPS-197 order
    for (int i = 0; i < AES_NUM_RKS; i++) {
        for (int j = 0; j < 16; j++) {
            RoundKeys[i * 16 + j] = RK_raw[i][15 - j];
        }
    }

    for (int i = 0; i < 16; i++) {
        C[i] = C_raw[15 - i];
    }

    // Run the decryption module 
    Decrypt(C, RoundKeys, P);

    // Reverse the plaintext from FIPS-197 order to RTL bit/byte order
    for (int i = 0; i < 16; i++) {
        P_raw[i] = P[15 - i];
    }

    // This is the end of the specification datapath
    Hector::endCapture();
}
