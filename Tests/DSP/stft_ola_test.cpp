#include "audioforge/stft.h"

#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <vector>

namespace {

bool check(bool condition, const char* description) {
    if (!condition) {
        std::fprintf(stderr, "FAIL: %s\n", description);
    }
    return condition;
}

// Deterministic synthetic signal: two tones plus LCG noise, distinct per channel.
std::vector<float> synthetic_interleaved(uint64_t frames, uint32_t channels,
                                         uint32_t sample_rate) {
    std::vector<float> samples(static_cast<size_t>(frames * channels));
    uint32_t state = 0x1234567u;
    for (uint64_t frame = 0; frame < frames; ++frame) {
        for (uint32_t channel = 0; channel < channels; ++channel) {
            state = state * 1664525u + 1013904223u;
            const double noise =
                (static_cast<double>(state >> 8) / 16777216.0 - 0.5) * 0.1;
            const double t = static_cast<double>(frame) / sample_rate;
            const double tone =
                0.4 * std::sin(2.0 * M_PI * (220.0 + 110.0 * channel) * t) +
                0.2 * std::sin(2.0 * M_PI * 5000.0 * t + channel);
            samples[static_cast<size_t>(frame * channels + channel)] =
                static_cast<float>(tone + noise);
        }
    }
    return samples;
}

AudioForgeAudioBuffer input_for(const std::vector<float>& samples,
                                uint64_t frames, uint32_t channels,
                                uint32_t sample_rate) {
    AudioForgeAudioBuffer input = AUDIOFORGE_AUDIO_BUFFER_INIT;
    audioforge_audio_buffer_import(frames == 0 ? nullptr : samples.data(),
                                   frames, channels, sample_rate, &input);
    return input;
}

AudioForgeAudioBufferOutput output_for(std::vector<float>& samples,
                                       uint64_t capacity, uint32_t channels,
                                       uint32_t sample_rate) {
    AudioForgeAudioBufferOutput output = AUDIOFORGE_AUDIO_BUFFER_OUTPUT_INIT;
    output.samples = samples.empty() ? nullptr : samples.data();
    output.frame_capacity = capacity;
    output.channel_count = channels;
    output.sample_rate = sample_rate;
    return output;
}

AudioForgeSTFTRequest request_for(const AudioForgeAudioBuffer* input,
                                  AudioForgeAudioBufferOutput* output,
                                  uint32_t fft_size, uint32_t hop_size) {
    AudioForgeSTFTRequest request = AUDIOFORGE_STFT_REQUEST_INIT;
    request.input = input;
    request.output = output;
    request.fft_size = fft_size;
    request.hop_size = hop_size;
    return request;
}

double max_abs_error(const std::vector<float>& a, const std::vector<float>& b,
                     size_t count) {
    double worst = 0.0;
    for (size_t index = 0; index < count; ++index) {
        const double difference =
            std::fabs(static_cast<double>(a[index]) - b[index]);
        if (!(difference <= worst)) {
            worst = difference;
        }
    }
    return worst;
}

constexpr double kIdentityTolerance = 2e-5;

bool identity_case(uint64_t frames, uint32_t channels, uint32_t sample_rate,
                   uint32_t fft_size, uint32_t hop_size, const char* label) {
    const std::vector<float> source =
        synthetic_interleaved(frames, channels, sample_rate);
    const std::vector<float> pristine = source;
    const uint64_t capacity = frames + 7;  // larger than needed on purpose
    std::vector<float> destination(
        static_cast<size_t>(capacity * channels), -999.0f);

    AudioForgeAudioBuffer input =
        input_for(source, frames, channels, sample_rate);
    AudioForgeAudioBufferOutput output =
        output_for(destination, capacity, channels, sample_rate);
    const AudioForgeSTFTRequest request =
        request_for(&input, &output, fft_size, hop_size);

    const size_t sample_count = static_cast<size_t>(frames * channels);
    bool ok = true;
    const AudioForgeStatus status = audioforge_stft_process(&request);
    const double after_error = max_abs_error(source, destination, sample_count);
    std::fprintf(stderr, "%s: max |error| = %.3g\n", label, after_error);
    ok &= check(status == AUDIOFORGE_STATUS_OK, label);
    ok &= check(output.frame_count == frames,
                "identity STFT/OLA preserves frame count");
    ok &= check(output.channel_count == channels &&
                    output.sample_rate == sample_rate,
                "identity STFT/OLA preserves channels and sample rate");
    ok &= check(after_error <= kIdentityTolerance,
                "identity STFT/OLA reconstructs samples within tolerance");
    ok &= check(source == pristine, "identity STFT/OLA leaves input unchanged");
    bool tail_untouched = true;
    for (size_t index = sample_count; index < destination.size(); ++index) {
        tail_untouched &= destination[index] == -999.0f;
    }
    ok &= check(tail_untouched,
                "identity STFT/OLA writes only frame_count frames");
    return ok;
}

bool test_identity_reconstruction() {
    bool ok = true;
    ok &= identity_case(48000, 1, 48000, 1024, 256, "mono 1 s N=1024 hop=256");
    ok &= identity_case(12345, 2, 44100, 512, 64, "stereo N=512 hop=64 (R=8)");
    ok &= identity_case(100, 2, 48000, 2048, 512, "buffer shorter than FFT");
    ok &= identity_case(9001, 3, 96000, 16, 1, "minimum FFT, R=16");
    return ok;
}

bool test_channels_not_mixed() {
    // Channel 0 silent, channel 1 a full-scale impulse train. Any channel
    // mixing or interleave mistake leaks energy into channel 0.
    const uint64_t frames = 4096;
    std::vector<float> source(static_cast<size_t>(frames * 2), 0.0f);
    for (uint64_t frame = 0; frame < frames; frame += 333) {
        source[static_cast<size_t>(frame * 2 + 1)] = 1.0f;
    }
    std::vector<float> destination(source.size(), -1.0f);
    AudioForgeAudioBuffer input = input_for(source, frames, 2, 48000);
    AudioForgeAudioBufferOutput output =
        output_for(destination, frames, 2, 48000);
    const AudioForgeSTFTRequest request =
        request_for(&input, &output, 256, 64);
    bool ok = check(audioforge_stft_process(&request) == AUDIOFORGE_STATUS_OK,
                    "stereo impulse identity succeeds");
    double leak = 0.0;
    for (uint64_t frame = 0; frame < frames; ++frame) {
        leak = std::fmax(leak, std::fabs(destination[frame * 2]));
    }
    ok &= check(leak <= kIdentityTolerance, "silent channel stays silent");
    ok &= check(max_abs_error(source, destination, source.size()) <=
                    kIdentityTolerance,
                "impulse train reconstructed on its own channel");
    return ok;
}

bool test_zero_frames() {
    std::vector<float> empty;
    AudioForgeAudioBuffer input = input_for(empty, 0, 2, 48000);
    AudioForgeAudioBufferOutput output = output_for(empty, 0, 2, 48000);
    output.frame_count = 77;
    const AudioForgeSTFTRequest request =
        request_for(&input, &output, 1024, 256);
    return check(audioforge_stft_process(&request) == AUDIOFORGE_STATUS_OK,
                 "zero-frame buffer is accepted") &&
           check(output.frame_count == 0, "zero-frame output has zero frames");
}

struct CallbackLog {
    uint64_t calls = 0;
    uint64_t max_frame_index = 0;
    uint32_t bin_count = 0;
    bool channels_ok = true;
    bool dc_nyquist_imag_zero = true;
};

int32_t counting_callback(float* real, float* imaginary, uint32_t bin_count,
                          uint32_t channel_index, uint64_t frame_index,
                          void* context) {
    (void)real;
    auto* log = static_cast<CallbackLog*>(context);
    ++log->calls;
    log->bin_count = bin_count;
    log->channels_ok &= channel_index < 2;
    if (frame_index > log->max_frame_index) {
        log->max_frame_index = frame_index;
    }
    log->dc_nyquist_imag_zero &=
        imaginary[0] == 0.0f && imaginary[bin_count - 1] == 0.0f;
    return 0;
}

bool test_spectrum_callback_framing() {
    // frames=1000, N=256, hop=64: left padding N-hop=192, analysis frames
    // start at -192 + m*64 while start < 1000 -> ceil(1192/64) = 19.
    const uint64_t frames = 1000;
    const std::vector<float> source = synthetic_interleaved(frames, 2, 48000);
    std::vector<float> destination(source.size(), 0.0f);
    AudioForgeAudioBuffer input = input_for(source, frames, 2, 48000);
    AudioForgeAudioBufferOutput output =
        output_for(destination, frames, 2, 48000);
    AudioForgeSTFTRequest request = request_for(&input, &output, 256, 64);
    CallbackLog log;
    request.spectrum_callback = counting_callback;
    request.callback_context = &log;
    bool ok = check(audioforge_stft_process(&request) == AUDIOFORGE_STATUS_OK,
                    "callback STFT succeeds");
    ok &= check(log.calls == 19 * 2, "callback runs once per frame per channel");
    ok &= check(log.max_frame_index == 18, "frame indices are zero-based");
    ok &= check(log.bin_count == 129, "bin count is N/2 + 1");
    ok &= check(log.channels_ok, "callback channel index is in range");
    ok &= check(log.dc_nyquist_imag_zero,
                "DC and Nyquist bins carry zero imaginary part");
    ok &= check(max_abs_error(source, destination, source.size()) <=
                    kIdentityTolerance,
                "observing-only callback keeps identity");
    return ok;
}

struct LowPassContext {
    uint32_t cutoff_bin;
};

int32_t low_pass_callback(float* real, float* imaginary, uint32_t bin_count,
                          uint32_t channel_index, uint64_t frame_index,
                          void* context) {
    (void)channel_index;
    (void)frame_index;
    const auto* low_pass = static_cast<LowPassContext*>(context);
    for (uint32_t bin = low_pass->cutoff_bin; bin < bin_count; ++bin) {
        real[bin] = 0.0f;
        imaginary[bin] = 0.0f;
    }
    return 0;
}

bool test_spectral_domain_is_real() {
    // Proves the callback sees a genuine frequency-domain frame: removing
    // bins above 2 kHz must cancel the 6 kHz tone and keep the 375 Hz tone.
    const uint32_t rate = 48000;
    const uint64_t frames = 24000;
    std::vector<float> low(frames), mixed(frames);
    for (uint64_t frame = 0; frame < frames; ++frame) {
        const double t = static_cast<double>(frame) / rate;
        low[frame] = static_cast<float>(0.5 * std::sin(2.0 * M_PI * 375.0 * t));
        mixed[frame] = low[frame] +
            static_cast<float>(0.3 * std::sin(2.0 * M_PI * 6000.0 * t));
    }
    std::vector<float> destination(frames, 0.0f);
    AudioForgeAudioBuffer input = input_for(mixed, frames, 1, rate);
    AudioForgeAudioBufferOutput output = output_for(destination, frames, 1, rate);
    AudioForgeSTFTRequest request = request_for(&input, &output, 1024, 256);
    LowPassContext context{2000u * 1024u / rate};
    request.spectrum_callback = low_pass_callback;
    request.callback_context = &context;
    bool ok = check(audioforge_stft_process(&request) == AUDIOFORGE_STATUS_OK,
                    "low-pass callback STFT succeeds");
    // The tone starts and stops abruptly at the buffer edges; band-limiting
    // that step rings (Gibbs) within one FFT length of each edge, so the
    // comparison covers the interior frames [N, frames - N) only.
    const size_t edge = 1024;
    double error = 0.0;
    for (size_t frame = edge; frame < frames - edge; ++frame) {
        error = std::fmax(error, std::fabs(static_cast<double>(destination[frame]) -
                                           low[frame]));
    }
    std::fprintf(stderr, "low-pass interior residual vs 375 Hz tone: %.3g\n",
                 error);
    ok &= check(error <= 1e-3, "zeroed high bins remove only the 6 kHz tone");
    return ok;
}

int32_t nan_callback(float* real, float*, uint32_t, uint32_t, uint64_t, void*) {
    real[1] = NAN;
    return 0;
}

struct AbortLog {
    uint64_t calls = 0;
};

int32_t abort_on_fourth_call(float*, float*, uint32_t, uint32_t, uint64_t,
                             void* context) {
    auto* log = static_cast<AbortLog*>(context);
    ++log->calls;
    return log->calls == 4 ? 7 : 0;
}

bool test_callback_abort_stops_and_zeroes() {
    const uint64_t frames = 2048;
    const std::vector<float> source = synthetic_interleaved(frames, 2, 48000);
    std::vector<float> destination(source.size(), 5.0f);
    AudioForgeAudioBuffer input = input_for(source, frames, 2, 48000);
    AudioForgeAudioBufferOutput output = output_for(destination, frames, 2, 48000);
    AudioForgeSTFTRequest request = request_for(&input, &output, 256, 64);
    AbortLog log;
    request.spectrum_callback = abort_on_fourth_call;
    request.callback_context = &log;
    bool ok = check(audioforge_stft_process(&request) ==
                        AUDIOFORGE_STATUS_INVALID_ARGUMENT,
                    "nonzero callback return aborts with INVALID_ARGUMENT");
    ok &= check(log.calls == 4, "no callback runs after an abort");
    bool zeroed = true;
    for (float sample : destination) {
        zeroed &= sample == 0.0f;
    }
    ok &= check(zeroed && output.frame_count == 0,
                "aborted request zeroes output and frame count");
    return ok;
}

bool test_non_finite_callback_output_rejected() {
    const uint64_t frames = 2048;
    const std::vector<float> source = synthetic_interleaved(frames, 1, 48000);
    std::vector<float> destination(frames, 5.0f);
    AudioForgeAudioBuffer input = input_for(source, frames, 1, 48000);
    AudioForgeAudioBufferOutput output = output_for(destination, frames, 1, 48000);
    AudioForgeSTFTRequest request = request_for(&input, &output, 256, 64);
    request.spectrum_callback = nan_callback;
    bool ok = check(audioforge_stft_process(&request) ==
                        AUDIOFORGE_STATUS_INVALID_ARGUMENT,
                    "non-finite spectrum from callback is rejected");
    bool zeroed = true;
    for (float sample : destination) {
        zeroed &= sample == 0.0f;
    }
    ok &= check(zeroed && output.frame_count == 0,
                "rejected callback result zeroes output and frame count");
    return ok;
}

bool expect_rejected(const AudioForgeSTFTRequest& request,
                     const std::vector<float>& destination, float sentinel,
                     const AudioForgeAudioBufferOutput* output,
                     const char* label) {
    const AudioForgeStatus status = audioforge_stft_process(&request);
    bool untouched = true;
    for (float sample : destination) {
        untouched &= sample == sentinel;
    }
    // An undersized request record is not trusted, so nothing it points to
    // is modified; otherwise the output frame count is reset to zero.
    const uint64_t expected_frames =
        request.struct_size < sizeof(AudioForgeSTFTRequest) ? 123 : 0;
    return check(status == AUDIOFORGE_STATUS_INVALID_ARGUMENT, label) &&
           check(untouched, "rejected request leaves output samples untouched") &&
           check(output == nullptr || output->frame_count == expected_frames,
                 "rejected request reports the expected output frame count");
}

bool test_invalid_parameters_rejected() {
    const uint64_t frames = 4096;
    std::vector<float> source = synthetic_interleaved(frames, 2, 48000);
    const float sentinel = -7.0f;
    std::vector<float> destination(source.size(), sentinel);
    AudioForgeAudioBuffer input = input_for(source, frames, 2, 48000);
    AudioForgeAudioBufferOutput output =
        output_for(destination, frames, 2, 48000);
    const AudioForgeSTFTRequest valid = request_for(&input, &output, 512, 128);
    bool ok = true;

    ok &= check(audioforge_stft_process(nullptr) ==
                    AUDIOFORGE_STATUS_INVALID_ARGUMENT,
                "null request is rejected");

    auto with = [&](auto mutate, const char* label) {
        AudioForgeSTFTRequest request = valid;
        AudioForgeAudioBufferOutput local_output = output;
        AudioForgeAudioBuffer local_input = input;
        request.output = &local_output;
        request.input = &local_input;
        local_output.frame_count = 123;
        mutate(request, local_input, local_output);
        return expect_rejected(request, destination, sentinel,
                               request.output, label);
    };

    using R = AudioForgeSTFTRequest;
    using I = AudioForgeAudioBuffer;
    using O = AudioForgeAudioBufferOutput;
    ok &= with([](R& r, I&, O&) { r.struct_size = 4; }, "short request struct");
    ok &= with([](R& r, I&, O&) { r.api_version.major += 1; },
               "API major version mismatch");
    ok &= with([](R& r, I&, O&) { r.reserved = 1; }, "reserved field nonzero");
    ok &= with([](R& r, I&, O&) { r.input = nullptr; }, "null input");
    ok &= with([](R& r, I&, O&) { r.output = nullptr; }, "null output");
    ok &= with([](R& r, I&, O&) { r.fft_size = 0; }, "zero FFT size");
    ok &= with([](R& r, I&, O&) { r.fft_size = 8; r.hop_size = 2; },
               "FFT size below minimum");
    ok &= with([](R& r, I&, O&) { r.fft_size = 32768; r.hop_size = 8192; },
               "FFT size above maximum");
    ok &= with([](R& r, I&, O&) { r.fft_size = 768; r.hop_size = 192; },
               "non power-of-two FFT size");
    ok &= with([](R& r, I&, O&) { r.hop_size = 0; }, "zero hop");
    ok &= with([](R& r, I&, O&) { r.hop_size = 256; },
               "hop = N/2 lacks squared-Hann COLA");
    ok &= with([](R& r, I&, O&) { r.hop_size = 16; },
               "overlap above 16 is unbounded cost");
    ok &= with([](R& r, I&, O&) { r.hop_size = 100; },
               "hop that does not divide N");
    ok &= with([](R&, I& i, O&) { i.channel_count = 0; }, "zero channels");
    ok &= with([](R&, I& i, O&) { i.sample_rate = 1; }, "invalid sample rate");
    ok &= with([](R&, I&, O& o) { o.channel_count = 1; }, "channel mismatch");
    ok &= with([](R&, I&, O& o) { o.sample_rate = 44100; },
               "sample-rate mismatch");
    ok &= with([](R&, I&, O& o) { o.frame_capacity = frames - 1; },
               "output capacity too small");
    ok &= with([](R&, I&, O& o) { o.samples = nullptr; }, "null output samples");
    ok &= with([](R&, I&, O& o) { o.reserved = 1; }, "output reserved nonzero");
    ok &= with([](R&, I&, O& o) { o.struct_size = 4; }, "short output struct");
    ok &= with([&](R&, I& i, O&) { i.samples = destination.data(); },
               "input and output storage overlap");
    // Huge frame counts must be rejected by the cost bound before any sample
    // is read, so a tiny backing array is safe here.
    ok &= with([](R&, I& i, O& o) {
                   i.frame_count = UINT64_C(1) << 40;
                   o.frame_capacity = UINT64_C(1) << 40;
               },
               "work above the transform budget");

    source[777] = INFINITY;
    ok &= with([](R&, I&, O&) {}, "non-finite input sample");
    source[777] = 0.0f;
    ok &= check(audioforge_stft_process(&valid) == AUDIOFORGE_STATUS_OK,
                "the base request is valid");
    return ok;
}

}  // namespace

int main() {
    bool ok = true;
    ok &= test_identity_reconstruction();
    ok &= test_channels_not_mixed();
    ok &= test_zero_frames();
    ok &= test_spectrum_callback_framing();
    ok &= test_spectral_domain_is_real();
    ok &= test_non_finite_callback_output_rejected();
    ok &= test_callback_abort_stops_and_zeroes();
    ok &= test_invalid_parameters_rejected();
    if (!ok) {
        return EXIT_FAILURE;
    }
    std::puts("AudioForgeSTFTTests passed");
    return EXIT_SUCCESS;
}
