#include "audioforge/stft.h"

#include <Accelerate/Accelerate.h>

#include <cmath>
#include <cstdint>
#include <cstring>
#include <new>
#include <vector>

namespace {

bool is_power_of_two(uint32_t value) {
    return value != 0 && (value & (value - 1)) == 0;
}

uint32_t log2_of(uint32_t power_of_two) {
    uint32_t bits = 0;
    while ((UINT32_C(1) << bits) < power_of_two) {
        ++bits;
    }
    return bits;
}

bool storage_overlaps(const float* first, const float* second, size_t count) {
    const auto a = reinterpret_cast<uintptr_t>(first);
    const auto b = reinterpret_cast<uintptr_t>(second);
    const uintptr_t bytes = static_cast<uintptr_t>(count) * sizeof(float);
    return a < b + bytes && b < a + bytes;
}

struct FFTSetupOwner {
    FFTSetup setup = nullptr;
    ~FFTSetupOwner() {
        if (setup != nullptr) {
            vDSP_destroy_fftsetup(setup);
        }
    }
};

// Validates everything that can be checked without reading samples and
// returns the number of analysis frames per channel through frame_total.
bool validate_shape(const AudioForgeSTFTRequest* request,
                    uint64_t* frame_total) {
    if (request == nullptr || request->struct_size < sizeof(*request) ||
        request->api_version.major != AUDIOFORGE_API_VERSION_MAJOR ||
        request->reserved != 0) {
        return false;
    }
    const AudioForgeAudioBuffer* input = request->input;
    const AudioForgeAudioBufferOutput* output = request->output;
    if (audioforge_audio_buffer_validate(input) != AUDIOFORGE_STATUS_OK ||
        output == nullptr || output->struct_size < sizeof(*output) ||
        output->reserved != 0 ||
        output->channel_count != input->channel_count ||
        output->sample_rate != input->sample_rate ||
        output->frame_capacity < input->frame_count ||
        (input->frame_count != 0 && output->samples == nullptr)) {
        return false;
    }

    const uint32_t size = request->fft_size;
    const uint32_t hop = request->hop_size;
    if (!is_power_of_two(size) || size < AUDIOFORGE_STFT_MIN_FFT_SIZE ||
        size > AUDIOFORGE_STFT_MAX_FFT_SIZE || !is_power_of_two(hop) ||
        hop > size / AUDIOFORGE_STFT_MIN_OVERLAP ||
        size / hop > AUDIOFORGE_STFT_MAX_OVERLAP) {
        return false;
    }

    const uint64_t frames = input->frame_count;
    if (frames == 0) {
        *frame_total = 0;
        return true;
    }
    // Every frame touches at least one transform point, so this pre-check
    // also keeps the padded length below from overflowing.
    if (frames > AUDIOFORGE_STFT_MAX_TRANSFORM_POINTS) {
        return false;
    }
    const uint64_t padded = frames + (size - hop);
    const uint64_t analysis_frames = (padded + hop - 1) / hop;
    if (analysis_frames >
        AUDIOFORGE_STFT_MAX_TRANSFORM_POINTS / input->channel_count / size) {
        return false;
    }
    if (storage_overlaps(input->samples, output->samples,
                         static_cast<size_t>(frames * input->channel_count))) {
        return false;
    }
    *frame_total = analysis_frames;
    return true;
}

bool all_finite(const float* samples, size_t count) {
    for (size_t index = 0; index < count; ++index) {
        if (!std::isfinite(samples[index])) {
            return false;
        }
    }
    return true;
}

}  // namespace

extern "C" AudioForgeStatus audioforge_stft_process(
    const AudioForgeSTFTRequest* request) {
    if (request != nullptr && request->struct_size >= sizeof(*request) &&
        request->output != nullptr) {
        request->output->frame_count = 0;
    }

    uint64_t analysis_frames = 0;
    if (!validate_shape(request, &analysis_frames)) {
        return AUDIOFORGE_STATUS_INVALID_ARGUMENT;
    }
    const AudioForgeAudioBuffer& input = *request->input;
    AudioForgeAudioBufferOutput& output = *request->output;
    const uint64_t frames = input.frame_count;
    const uint32_t channels = input.channel_count;
    const size_t sample_count = static_cast<size_t>(frames * channels);
    if (frames == 0) {
        return AUDIOFORGE_STATUS_OK;
    }
    if (!all_finite(input.samples, sample_count)) {
        return AUDIOFORGE_STATUS_INVALID_ARGUMENT;
    }

    const uint32_t size = request->fft_size;
    const uint32_t half = size / 2;
    const uint32_t hop = request->hop_size;
    const uint32_t overlap = size / hop;

    std::vector<float> window;
    std::vector<float> frame;
    std::vector<float> split_real;
    std::vector<float> split_imag;
    std::vector<float> bins_real;
    std::vector<float> bins_imag;
    FFTSetupOwner fft;
    try {
        window.resize(size);
        frame.resize(size);
        split_real.resize(half);
        split_imag.resize(half);
        if (request->spectrum_callback != nullptr) {
            bins_real.resize(half + 1);
            bins_imag.resize(half + 1);
        }
    } catch (const std::bad_alloc&) {
        return AUDIOFORGE_STATUS_OUT_OF_MEMORY;
    }
    const vDSP_Length log2_size = log2_of(size);
    fft.setup = vDSP_create_fftsetup(log2_size, kFFTRadix2);
    if (fft.setup == nullptr) {
        return AUDIOFORGE_STATUS_OUT_OF_MEMORY;
    }

    for (uint32_t n = 0; n < size; ++n) {
        window[n] = static_cast<float>(
            0.5 - 0.5 * std::cos(2.0 * M_PI * n / static_cast<double>(size)));
    }
    // vDSP's packed real FFT scales forward by 2; the inverse scales by N.
    // Unpacked callback bins are true DFT values, so only N remains then.
    const float inverse_scale = request->spectrum_callback != nullptr
        ? 1.0f / static_cast<float>(size)
        : 1.0f / (2.0f * static_cast<float>(size));
    // Squared periodic Hann sums to 3 * overlap / 8 for overlap >= 4.
    const float ola_normalization =
        8.0f / (3.0f * static_cast<float>(overlap));

    std::memset(output.samples, 0, sample_count * sizeof(float));
    const int64_t first_start = -static_cast<int64_t>(size - hop);
    DSPSplitComplex split{split_real.data(), split_imag.data()};

    for (uint32_t channel = 0; channel < channels; ++channel) {
        for (uint64_t index = 0; index < analysis_frames; ++index) {
            const int64_t start =
                first_start + static_cast<int64_t>(index * hop);
            for (uint32_t n = 0; n < size; ++n) {
                const int64_t t = start + n;
                frame[n] = (t >= 0 && static_cast<uint64_t>(t) < frames)
                    ? input.samples[static_cast<size_t>(t) * channels + channel] *
                          window[n]
                    : 0.0f;
            }
            vDSP_ctoz(reinterpret_cast<const DSPComplex*>(frame.data()), 2,
                      &split, 1, half);
            vDSP_fft_zrip(fft.setup, &split, 1, log2_size, kFFTDirection_Forward);

            if (request->spectrum_callback != nullptr) {
                bins_real[0] = split_real[0] * 0.5f;
                bins_imag[0] = 0.0f;
                bins_real[half] = split_imag[0] * 0.5f;
                bins_imag[half] = 0.0f;
                for (uint32_t k = 1; k < half; ++k) {
                    bins_real[k] = split_real[k] * 0.5f;
                    bins_imag[k] = split_imag[k] * 0.5f;
                }
                const int32_t verdict = request->spectrum_callback(
                    bins_real.data(), bins_imag.data(), half + 1, channel,
                    index, request->callback_context);
                if (verdict != 0 || !all_finite(bins_real.data(), half + 1) ||
                    !all_finite(bins_imag.data() + 1, half - 1)) {
                    std::memset(output.samples, 0, sample_count * sizeof(float));
                    return AUDIOFORGE_STATUS_INVALID_ARGUMENT;
                }
                split_real[0] = bins_real[0];
                split_imag[0] = bins_real[half];
                for (uint32_t k = 1; k < half; ++k) {
                    split_real[k] = bins_real[k];
                    split_imag[k] = bins_imag[k];
                }
            }

            vDSP_fft_zrip(fft.setup, &split, 1, log2_size, kFFTDirection_Inverse);
            vDSP_ztoc(&split, 1, reinterpret_cast<DSPComplex*>(frame.data()), 2,
                      half);
            for (uint32_t n = 0; n < size; ++n) {
                const int64_t t = start + n;
                if (t >= 0 && static_cast<uint64_t>(t) < frames) {
                    output.samples[static_cast<size_t>(t) * channels + channel] +=
                        frame[n] * inverse_scale * window[n];
                }
            }
        }
    }

    for (size_t index = 0; index < sample_count; ++index) {
        output.samples[index] *= ola_normalization;
    }
    if (!all_finite(output.samples, sample_count)) {
        std::memset(output.samples, 0, sample_count * sizeof(float));
        return AUDIOFORGE_STATUS_INVALID_ARGUMENT;
    }
    output.frame_count = frames;
    return AUDIOFORGE_STATUS_OK;
}
