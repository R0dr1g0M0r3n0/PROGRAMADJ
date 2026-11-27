#ifndef AUDIOFORGE_SPECTRAL_LOW_PASS_HPP
#define AUDIOFORGE_SPECTRAL_LOW_PASS_HPP

#include "audioforge/stft.h"

#include <algorithm>
#include <bit>
#include <cmath>
#include <cstddef>
#include <optional>

namespace audioforge {

inline std::optional<uint32_t> first_low_pass_stop_bin(
    uint32_t fft_size, uint32_t sample_rate, double cutoff_hz) {
    if (!std::has_single_bit(fft_size) || fft_size < AUDIOFORGE_STFT_MIN_FFT_SIZE ||
        fft_size > AUDIOFORGE_STFT_MAX_FFT_SIZE || sample_rate == 0 ||
        !std::isfinite(cutoff_hz) || cutoff_hz <= 0 || cutoff_hz >= sample_rate / 2.0) {
        return std::nullopt;
    }

    const double scaled_cutoff = cutoff_hz * fft_size;
    const auto last_bin = static_cast<uint32_t>(scaled_cutoff / sample_rate);
    // Division can round up to a bin when the cutoff is just below its center.
    const double scaled_bin = static_cast<double>(last_bin) * sample_rate;
    return scaled_bin > scaled_cutoff ? last_bin : last_bin + 1;
}

inline void zero_low_pass_stop_bins(
    float* real, float* imaginary, std::size_t bin_count, uint32_t first_stop_bin) {
    std::fill(real + first_stop_bin, real + bin_count, 0.0f);
    std::fill(imaginary + first_stop_bin, imaginary + bin_count, 0.0f);
}

}  // namespace audioforge

#endif
