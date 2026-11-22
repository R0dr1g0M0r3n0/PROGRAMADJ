#include "audioforge/engine.h"

#include <cmath>
#include <cstdio>
#include <cstdlib>

extern "C" AudioForgeStatus audioforge_gain_apply(
    const AudioForgeAudioBuffer* input,
    float gain,
    AudioForgeAudioBufferOutput* output);

extern "C" AudioForgeStatus audioforge_sample_edit_interpolate(
    const AudioForgeAudioBuffer* input,
    uint64_t start_frame,
    uint64_t end_frame,
    uint32_t channel_index,
    AudioForgeAudioBufferOutput* output);

extern "C" AudioForgeStatus audioforge_sample_edit_smooth(
    const AudioForgeAudioBuffer* input,
    uint64_t start_frame,
    uint64_t end_frame,
    uint32_t channel_index,
    AudioForgeAudioBufferOutput* output);

extern "C" AudioForgeStatus audioforge_sample_edit_draw(
    const AudioForgeAudioBuffer* input,
    uint64_t start_frame,
    uint64_t end_frame,
    uint32_t channel_index,
    const float* drawn_samples,
    uint64_t drawn_sample_count,
    AudioForgeAudioBufferOutput* output);

static bool check(bool condition, const char* description) {
    if (!condition) {
        std::fprintf(stderr, "FAIL: %s\n", description);
    }
    return condition;
}

static AudioForgeAudioBufferOutput output_for(float* samples,
                                               uint64_t frame_capacity,
                                               uint32_t channel_count = 1,
                                               uint32_t sample_rate = 48000) {
    AudioForgeAudioBufferOutput output = AUDIOFORGE_AUDIO_BUFFER_OUTPUT_INIT;
    output.samples = samples;
    output.frame_capacity = frame_capacity;
    output.channel_count = channel_count;
    output.sample_rate = sample_rate;
    return output;
}

static bool test_bounded_sample_edits() {
    const float stereo_samples[] = {
        10.0f, 100.0f, 20.0f, 200.0f, 90.0f, 300.0f,
        40.0f, 400.0f, 50.0f, 500.0f};
    AudioForgeAudioBuffer input = AUDIOFORGE_AUDIO_BUFFER_INIT;
    if (!check(audioforge_audio_buffer_import(stereo_samples, 5, 2, 44100,
                                              &input) == AUDIOFORGE_STATUS_OK,
               "stereo sample-edit fixture imports")) {
        return false;
    }

    float interpolated[10];
    for (float& sample : interpolated) {
        sample = -999.0f;
    }
    auto interpolation_output = output_for(interpolated, 5, 2, 44100);
    if (!check(audioforge_sample_edit_interpolate(
                   &input, 2, 3, 0, &interpolation_output) ==
                   AUDIOFORGE_STATUS_OK,
               "interpolation accepts bounded target range") ||
        !check(interpolation_output.frame_count == 5,
               "interpolation preserves frame count") ||
        !check(interpolation_output.channel_count == 2 &&
                   interpolation_output.sample_rate == 44100,
               "interpolation preserves format metadata") ||
        !check(interpolated[0] == 10.0f && interpolated[1] == 100.0f &&
                   interpolated[2] == 20.0f && interpolated[3] == 200.0f &&
                   interpolated[4] == 30.0f && interpolated[5] == 300.0f &&
                   interpolated[6] == 40.0f && interpolated[7] == 400.0f &&
                   interpolated[8] == 50.0f && interpolated[9] == 500.0f,
               "interpolation edits only requested channel and frame")) {
        return false;
    }

    float multi_frame_interpolated[10];
    for (float& sample : multi_frame_interpolated) {
        sample = -999.0f;
    }
    auto multi_frame_output = output_for(multi_frame_interpolated, 5, 2,
                                         44100);
    if (!check(audioforge_sample_edit_interpolate(
                   &input, 1, 4, 0, &multi_frame_output) ==
                   AUDIOFORGE_STATUS_OK,
               "interpolation accepts multiple consecutive target frames") ||
        !check(multi_frame_interpolated[0] == 10.0f &&
                   multi_frame_interpolated[1] == 100.0f &&
                   multi_frame_interpolated[2] == 20.0f &&
                   multi_frame_interpolated[3] == 200.0f &&
                   multi_frame_interpolated[4] == 30.0f &&
                   multi_frame_interpolated[5] == 300.0f &&
                   multi_frame_interpolated[6] == 40.0f &&
                   multi_frame_interpolated[7] == 400.0f &&
                   multi_frame_interpolated[8] == 50.0f &&
                   multi_frame_interpolated[9] == 500.0f,
               "multi-frame interpolation fills the half-open range from anchors") ||
        !check(stereo_samples[4] == 90.0f &&
                   multi_frame_output.frame_count == 5 &&
                   multi_frame_output.channel_count == 2 &&
                   multi_frame_output.sample_rate == 44100,
               "multi-frame interpolation preserves input and metadata")) {
        return false;
    }

    if (!check(stereo_samples[0] == 10.0f && stereo_samples[1] == 100.0f &&
                   stereo_samples[2] == 20.0f && stereo_samples[3] == 200.0f &&
                   stereo_samples[4] == 90.0f && stereo_samples[5] == 300.0f &&
                   stereo_samples[6] == 40.0f && stereo_samples[7] == 400.0f &&
                   stereo_samples[8] == 50.0f && stereo_samples[9] == 500.0f,
               "interpolation preserves immutable input")) {
        return false;
    }

    auto aliased_output = output_for(const_cast<float*>(stereo_samples), 5, 2,
                                     44100);
    if (!check(audioforge_sample_edit_interpolate(
                   &input, 2, 3, 0, &aliased_output) ==
                   AUDIOFORGE_STATUS_INVALID_ARGUMENT,
               "interpolation rejects overlapping source and destination") ||
        !check(stereo_samples[4] == 90.0f && aliased_output.frame_count == 0,
               "overlapping-buffer rejection leaves samples and metadata intact")) {
        return false;
    }

    const float smoothing_samples[] = {3.0f, 30.0f, 6.0f, 60.0f,
                                       12.0f, 120.0f, 21.0f, 210.0f};
    AudioForgeAudioBuffer smoothing_input = AUDIOFORGE_AUDIO_BUFFER_INIT;
    if (!check(audioforge_audio_buffer_import(smoothing_samples, 4, 2, 48000,
                                              &smoothing_input) ==
                   AUDIOFORGE_STATUS_OK,
               "smoothing fixture imports")) {
        return false;
    }
    float smoothed[8];
    for (float& sample : smoothed) {
        sample = -999.0f;
    }
    auto smoothing_output = output_for(smoothed, 4, 2, 48000);
    if (!check(audioforge_sample_edit_smooth(
                   &smoothing_input, 0, 4, 0, &smoothing_output) ==
                   AUDIOFORGE_STATUS_OK,
               "smoothing accepts full-buffer range") ||
        !check(smoothed[0] == 4.0f && smoothed[1] == 30.0f &&
                   smoothed[2] == 7.0f && smoothed[3] == 60.0f &&
                   smoothed[4] == 13.0f && smoothed[5] == 120.0f &&
                   smoothed[6] == 18.0f && smoothed[7] == 210.0f,
               "smoothing uses centered source average and clamps edges") ||
        !check(smoothing_output.frame_count == 4 &&
                   smoothing_output.channel_count == 2 &&
                   smoothing_output.sample_rate == 48000,
               "smoothing preserves frame count and format") ||
        !check(smoothing_samples[0] == 3.0f && smoothing_samples[2] == 6.0f &&
                   smoothing_samples[4] == 12.0f &&
                   smoothing_samples[6] == 21.0f,
               "smoothing preserves immutable input")) {
        return false;
    }

    const auto expect_invalid_without_writes = [&](uint64_t start,
                                                    uint64_t end,
                                                    uint32_t channel,
                                                    bool interpolation,
                                                    const char* description) {
        float guarded[10];
        for (float& sample : guarded) {
            sample = 777.0f;
        }
        auto output = output_for(guarded, 5, 2, 44100);
        const AudioForgeStatus status = interpolation
            ? audioforge_sample_edit_interpolate(&input, start, end, channel,
                                                 &output)
            : audioforge_sample_edit_smooth(&input, start, end, channel,
                                           &output);
        bool unchanged = status == AUDIOFORGE_STATUS_INVALID_ARGUMENT;
        for (float sample : guarded) {
            unchanged = unchanged && sample == 777.0f;
        }
        return check(unchanged, description);
    };

    return expect_invalid_without_writes(1, 1, 0, false,
                                         "smoothing rejects empty range") &&
           expect_invalid_without_writes(1, 6, 0, false,
                                         "smoothing rejects end past frame count") &&
           expect_invalid_without_writes(1, 2, 2, false,
                                         "smoothing rejects invalid channel") &&
           expect_invalid_without_writes(0, 2, 0, true,
                                         "interpolation rejects missing left anchor") &&
           expect_invalid_without_writes(3, 5, 0, true,
                                         "interpolation rejects missing right anchor") &&
           expect_invalid_without_writes(2, 2, 0, true,
                                         "interpolation rejects empty range");
}

static bool test_draw_replaces_only_bounded_selected_channel() {
    const float source_samples[] = {0.1f, -0.1f, 0.2f, -0.2f,
                                    0.3f, -0.3f, 0.4f, -0.4f};
    AudioForgeAudioBuffer input = AUDIOFORGE_AUDIO_BUFFER_INIT;
    if (!check(audioforge_audio_buffer_import(source_samples, 4, 2, 48000,
                                              &input) == AUDIOFORGE_STATUS_OK,
               "draw fixture imports")) {
        return false;
    }
    const float stroke[] = {-0.75f, 0.5f};
    float output_samples[8];
    for (float& sample : output_samples) sample = 99.0f;
    auto output = output_for(output_samples, 4, 2, 48000);
    if (!check(audioforge_sample_edit_draw(&input, 1, 3, 1, stroke, 2,
                                          &output) == AUDIOFORGE_STATUS_OK,
               "draw accepts a bounded stroke") ||
        !check(output.frame_count == 4 && output.channel_count == 2 &&
                   output.sample_rate == 48000,
               "draw preserves output metadata") ||
        !check(output_samples[0] == 0.1f && output_samples[1] == -0.1f &&
                   output_samples[2] == 0.2f && output_samples[3] == -0.75f &&
                   output_samples[4] == 0.3f && output_samples[5] == 0.5f &&
                   output_samples[6] == 0.4f && output_samples[7] == -0.4f,
               "draw changes only selected channel and requested frames") ||
        !check(source_samples[3] == -0.2f && source_samples[5] == -0.3f,
               "draw preserves immutable source samples")) {
        return false;
    }

    const auto rejects_without_writes = [&](uint64_t start, uint64_t end,
                                             uint32_t channel,
                                             const float* values,
                                             uint64_t count,
                                             const char* description) {
        float guarded[8];
        for (float& sample : guarded) sample = 77.0f;
        auto destination = output_for(guarded, 4, 2, 48000);
        destination.frame_count = 123;
        const auto status = audioforge_sample_edit_draw(
            &input, start, end, channel, values, count, &destination);
        bool unchanged = status == AUDIOFORGE_STATUS_INVALID_ARGUMENT &&
                         destination.frame_count == 123;
        for (float sample : guarded) unchanged = unchanged && sample == 77.0f;
        return check(unchanged, description);
    };

    const float non_finite[] = {0.0f, NAN};
    const float out_of_range[] = {0.0f, 1.01f};
    return rejects_without_writes(1, 3, 1, stroke, 1,
                                  "draw rejects stroke length mismatch") &&
           rejects_without_writes(3, 5, 1, stroke, 2,
                                  "draw rejects frame ranges beyond source") &&
           rejects_without_writes(1, 3, 2, stroke, 2,
                                  "draw rejects invalid channel index") &&
           rejects_without_writes(1, 3, 1, non_finite, 2,
                                  "draw rejects non-finite amplitude") &&
           rejects_without_writes(1, 3, 1, out_of_range, 2,
                                  "draw rejects amplitudes outside normalized range") &&
           rejects_without_writes(1, 3, 1, nullptr, 2,
                                  "draw rejects missing stroke samples");
}

int main() {
    if (!test_bounded_sample_edits()) {
        return EXIT_FAILURE;
    }
    if (!test_draw_replaces_only_bounded_selected_channel()) {
        return EXIT_FAILURE;
    }

    const float impulse_samples[] = {1.0f, 0.0f, 0.0f};
    AudioForgeAudioBuffer impulse = AUDIOFORGE_AUDIO_BUFFER_INIT;
    if (!check(audioforge_audio_buffer_import(impulse_samples, 3, 1, 48000,
                                              &impulse) == AUDIOFORGE_STATUS_OK,
               "impulse fixture imports")) {
        return EXIT_FAILURE;
    }

    float impulse_output[3] = {0.0f, 0.0f, 0.0f};
    auto impulse_destination = output_for(impulse_output, 3);
    if (!check(audioforge_gain_apply(&impulse, 0.5f, &impulse_destination) ==
                   AUDIOFORGE_STATUS_OK,
               "gain accepts impulse input") ||
        !check(impulse_destination.frame_count == 3,
               "gain preserves impulse frame count") ||
        !check(impulse_output[0] == 0.5f && impulse_output[1] == 0.0f &&
                   impulse_output[2] == 0.0f,
               "gain applies deterministic impulse response")) {
        return EXIT_FAILURE;
    }

    const float silence_samples[] = {0.0f, 0.0f, 0.0f};
    AudioForgeAudioBuffer silence = AUDIOFORGE_AUDIO_BUFFER_INIT;
    if (!check(audioforge_audio_buffer_import(silence_samples, 3, 1, 48000,
                                              &silence) == AUDIOFORGE_STATUS_OK,
               "silence fixture imports")) {
        return EXIT_FAILURE;
    }

    float silence_output[3] = {9.0f, 9.0f, 9.0f};
    auto silence_destination = output_for(silence_output, 3);
    if (!check(audioforge_gain_apply(&silence, 4.0f, &silence_destination) ==
                   AUDIOFORGE_STATUS_OK,
               "gain accepts silence input") ||
        !check(silence_output[0] == 0.0f && silence_output[1] == 0.0f &&
                   silence_output[2] == 0.0f,
               "gain preserves silence")) {
        return EXIT_FAILURE;
    }

    float guarded_output[3] = {7.0f, 7.0f, 7.0f};
    auto insufficient_destination = output_for(guarded_output, 2);
    if (!check(audioforge_gain_apply(&impulse, 1.0f, &insufficient_destination) ==
                   AUDIOFORGE_STATUS_INVALID_ARGUMENT,
               "gain rejects insufficient output capacity") ||
        !check(guarded_output[0] == 7.0f && guarded_output[1] == 7.0f,
               "capacity failure leaves output samples untouched")) {
        return EXIT_FAILURE;
    }

    auto invalid_gain_destination = output_for(guarded_output, 3);
    if (!check(audioforge_gain_apply(&impulse, NAN, &invalid_gain_destination) ==
                   AUDIOFORGE_STATUS_INVALID_ARGUMENT,
               "gain rejects non-finite gain")) {
        return EXIT_FAILURE;
    }

    auto mismatched_destination = output_for(guarded_output, 3, 2);
    if (!check(audioforge_gain_apply(&impulse, 1.0f, &mismatched_destination) ==
                   AUDIOFORGE_STATUS_INVALID_ARGUMENT,
               "gain rejects format mismatch") ||
        !check(mismatched_destination.frame_count == 0,
               "format failure clears output frame count")) {
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
