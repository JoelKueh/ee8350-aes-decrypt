#include "Hector.h"
inline void cut_decrypt_state(int idx, unsigned char state[16]) {
    switch (idx) {
        case 0:   Hector::cutpoint("CP_STATE_0",  state); break;
        case 1:   Hector::cutpoint("CP_STATE_1",  state); break;
        case 2:   Hector::cutpoint("CP_STATE_2",  state); break;
        case 3:   Hector::cutpoint("CP_STATE_3",  state); break;
        case 4:   Hector::cutpoint("CP_STATE_4",  state); break;
        case 5:   Hector::cutpoint("CP_STATE_5",  state); break;
        case 6:   Hector::cutpoint("CP_STATE_6",  state); break;
        case 7:   Hector::cutpoint("CP_STATE_7",  state); break;
        case 8:   Hector::cutpoint("CP_STATE_8",  state); break;
        case 9:   Hector::cutpoint("CP_STATE_9",  state); break;
        case 10:  Hector::cutpoint("CP_STATE_10", state); break;
        case 11:  Hector::cutpoint("CP_STATE_11", state); break;
        case 12:  Hector::cutpoint("CP_STATE_12", state); break;
        case 13:  Hector::cutpoint("CP_STATE_13", state); break;
    }
}
