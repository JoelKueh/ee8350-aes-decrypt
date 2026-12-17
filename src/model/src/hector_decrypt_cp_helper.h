
#ifndef HECTOR_DECRYPT_CP_HELPER_H
#define HECTOR_DECRYPT_CP_HELPER_H

#include "Hector.h"

inline void cut_decrypt_state(int idx, unsigned char state[16]) {
    unsigned char cp[16];

    for (int i = 0; i < 16; i++) {
        cp[i] = state[15 - i];
    }

    switch (idx) {
        case 0:   Hector::cutpoint("CP_STATE_0",  cp); break;
        case 1:   Hector::cutpoint("CP_STATE_1",  cp); break;
        case 2:   Hector::cutpoint("CP_STATE_2",  cp); break;
        case 3:   Hector::cutpoint("CP_STATE_3",  cp); break;
        case 4:   Hector::cutpoint("CP_STATE_4",  cp); break;
        case 5:   Hector::cutpoint("CP_STATE_5",  cp); break;
        case 6:   Hector::cutpoint("CP_STATE_6",  cp); break;
        case 7:   Hector::cutpoint("CP_STATE_7",  cp); break;
        case 8:   Hector::cutpoint("CP_STATE_8",  cp); break;
        case 9:   Hector::cutpoint("CP_STATE_9",  cp); break;
        case 10:  Hector::cutpoint("CP_STATE_10", cp); break;
        case 11:  Hector::cutpoint("CP_STATE_11", cp); break;
        case 12:  Hector::cutpoint("CP_STATE_12", cp); break;
        case 13:  Hector::cutpoint("CP_STATE_13", cp); break;
    }

    for (int i = 0; i < 16; i++) {
        state[i] = cp[15 - i];
    }
}

#endif // HECTOR_DECRYPT_CP_HELPER_H
