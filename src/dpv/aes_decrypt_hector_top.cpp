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

void hector_wrapper()
{
    // Set the cutpoint names for the different internal states
    static const char* state_names[14] = {
        "CP_STATE_0", "CP_STATE_1", "CP_STATE_2", "CP_STATE_3", "CP_STATE_4",
        "CP_STATE_5", "CP_STATE_6", "CP_STATE_7", "CP_STATE_8", "CP_STATE_9",
        "CP_STATE_10", "CP_STATE_11", "CP_STATE_12", "CP_STATE_13"
    };

    // Raw input coming from HECTOR (matches DUT layout)
    unsigned char C_raw[16];
    unsigned char P_raw[16];
    unsigned char RK_raw[AES_NUM_RKS][16];
    unsigned char State_raw[AES_NUM_ROUNDS][16];

    // Byte-reversed input compatible with the MATLAB model
    unsigned char C[16];
    unsigned char RoundKeys[AES_RK_BYTES];
    unsigned char RoundStates[AES_STATE_BYTES];
    unsigned char P[16];
    unsigned char cp_rk[16];

    // Register the inputs with HECTOR
    Hector::registerInput("C", C_raw);
    Hector::registerInput("RK_raw", RK_raw);
    Hector::registerOutput("P", P_raw);

    // This is the start of the specification datapath
    Hector::beginCapture();

    // Reverse primary inputs from RTL bit/byte order into FIPS-197 order
    for (int i = 0; i < AES_NUM_RKS; i++) {
        for (int j = 0; j < 16; j++) {
            RoundKeys[i] = RK_raw[i][15 - j];
        }
    }

    for (int i = 0; i < 16; i++) {
        C[i] = C_raw[15 - i];
    }

    // Run the decryption module 
}
