#ifndef AUDIOFORGE_STFT_H
#define AUDIOFORGE_STFT_H

#include "audioforge/engine.h"

#ifdef __cplusplus
extern "C" {
#endif

#define AUDIOFORGE_STFT_MIN_FFT_SIZE 16u
#define AUDIOFORGE_STFT_MAX_FFT_SIZE 16384u
#define AUDIOFORGE_STFT_MIN_OVERLAP 4u
#define AUDIOFORGE_STFT_MAX_OVERLAP 16u
/* Upper bound on (analysis frames per channel) x channels x fft_size for one
 * call. Requests above it are rejected before any sample is read. */
#define AUDIOFORGE_STFT_MAX_TRANSFORM_POINTS (UINT64_C(1) << 31)

/* Optional per-frame spectral hook. real/imaginary hold bins
 * 0..fft_size/2 (bin_count = fft_size/2 + 1) of the unnormalized DFT of one
 * Hann-windowed analysis frame: X[k] = sum_n w[n] x[n] e^{-2 pi i k n / N}.
 * imaginary[0] and imaginary[bin_count - 1] are zero on entry and ignored on
 * resynthesis. The callback may modify the bins in place. It runs
 * synchronously on the caller's thread, frame by frame in increasing
 * frame_index for each channel, and must not retain either pointer. Return 0
 * to continue; any nonzero value aborts the call immediately (no further
 * callbacks run). */
typedef int32_t (*AudioForgeSTFTSpectrumCallback)(float* real,
                                               float* imaginary,
                                               uint32_t bin_count,
                                               uint32_t channel_index,
                                               uint64_t frame_index,
                                               void* context);

typedef struct AudioForgeSTFTRequest {
    uint32_t struct_size;
    AudioForgeVersion api_version;
    uint32_t fft_size;
    uint32_t hop_size;
    uint32_t reserved;
    const AudioForgeAudioBuffer* input;
    AudioForgeAudioBufferOutput* output;
    AudioForgeSTFTSpectrumCallback spectrum_callback; /* NULL = identity */
    void* callback_context;
} AudioForgeSTFTRequest;

#define AUDIOFORGE_STFT_REQUEST_INIT \
    { (uint32_t)sizeof(AudioForgeSTFTRequest), AUDIOFORGE_API_VERSION_INIT, \
      0, 0, 0, NULL, NULL, NULL, NULL }

/* Synchronous short-time Fourier transform with weighted overlap-add
 * resynthesis over a borrowed interleaved float buffer. Each channel is
 * processed independently.
 *
 * Framing: periodic Hann window w[n] = 0.5 - 0.5 cos(2 pi n / N) applied on
 * analysis and on synthesis. fft_size N must be a power of two in
 * [AUDIOFORGE_STFT_MIN_FFT_SIZE, AUDIOFORGE_STFT_MAX_FFT_SIZE]; the overlap
 * N / hop_size must be a power of two in [AUDIOFORGE_STFT_MIN_OVERLAP,
 * AUDIOFORGE_STFT_MAX_OVERLAP], where the squared window sums to the constant
 * 3 * overlap / 8. Frames start at -(N - hop_size) + m * hop_size while the
 * start is below frame_count; out-of-range samples read as zero, so every
 * input sample receives full overlap and the output has exactly frame_count
 * frames. With no callback, the result reproduces the input within float
 * rounding.
 *
 * Output: a distinct caller-owned buffer whose channel count and sample rate
 * match the input and whose capacity is at least frame_count. Only the first
 * frame_count frames are written. Input and written output storage must not
 * overlap. The input is never modified or retained.
 *
 * Errors: a NULL or undersized request is rejected without modifying any
 * record or sample. Otherwise, when output is non-NULL its frame_count is
 * reset to zero on entry.
 * Invalid parameters, non-finite input samples, or work above
 * AUDIOFORGE_STFT_MAX_TRANSFORM_POINTS return INVALID_ARGUMENT without
 * writing output samples. A callback that aborts (nonzero return) or produces
 * non-finite bins or output returns INVALID_ARGUMENT with the written frames
 * zeroed. Scratch allocation
 * failure returns OUT_OF_MEMORY without writing output samples. */
AudioForgeStatus audioforge_stft_process(const AudioForgeSTFTRequest* request);

#ifdef __cplusplus
}
#endif

#endif
