/* BBWENet of Opus 1.6.1 alone: 10 ms of speech at 16 kHz to 10 ms at 48 kHz. */
#include <stdlib.h>
#include "osce.h"
#include "osce_structs.h"

/* `freq.c` mentions it in a function that BBWENet does not use, and linkers of Windows want it to be
 * somewhere. The real one is in `silk`, which is not here. */
float silk_burg_analysis(float a[], const float x[], const float min_gain, const int length, const int count,
                         const int order) {
    (void)a; (void)x; (void)min_gain; (void)length; (void)count; (void)order;
    abort();
}

typedef struct { OSCEModel model; silk_OSCE_BWE_struct state; } Bbwenet;

Bbwenet *bbwenet_new(void) {
    Bbwenet *b = calloc(1, sizeof(Bbwenet));
    if (b && osce_load_models(&b->model, 0, 0) != 0) { free(b); return 0; }
    if (b) osce_bwe_reset(&b->state);
    return b;
}
/* in: 160 samples, out: 480 */
void bbwenet_run(Bbwenet *b, const opus_int16 *in, opus_int16 *out) {
    opus_int16 narrow[160];
    int i;
    for (i = 0; i < 160; i++) narrow[i] = in[i];
    osce_bwe(&b->model, &b->state, out, narrow, 160, 0);
}
void bbwenet_free(Bbwenet *b) { free(b); }
