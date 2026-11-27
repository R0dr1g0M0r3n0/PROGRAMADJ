#include "audioforge/spectral_low_pass.hpp"

#include <array>
#include <cmath>
#include <cstdio>
#include <limits>

int main() {
    constexpr uint32_t fft_size = 16;
    constexpr uint32_t sample_rate = 48'000;
    constexpr double cutoff_hz = 6'000;
    const auto stop_bin = audioforge::first_low_pass_stop_bin(fft_size, sample_rate, cutoff_hz);
    if (stop_bin != 3 ||
        audioforge::first_low_pass_stop_bin(fft_size, sample_rate, std::nextafter(cutoff_hz, 0.0)) != 2 ||
        audioforge::first_low_pass_stop_bin(fft_size, sample_rate, 1.0) != 1 ||
        audioforge::first_low_pass_stop_bin(fft_size, sample_rate, 23'999.0) != 8 ||
        audioforge::first_low_pass_stop_bin(fft_size, 44'100, 5'600.0) != 3) {
        std::fputs("FAIL: low-pass cutoff must retain the boundary bin and use the actual sample rate\n", stderr);
        return 1;
    }

    std::array<float, 9> real{1, 2, 3, 4, 5, 6, 7, 8, 9};
    std::array<float, 9> imaginary{0, -2, -3, -4, -5, -6, -7, -8, 0};
    audioforge::zero_low_pass_stop_bins(real.data(), imaginary.data(), real.size(), *stop_bin);
    if (real != std::array<float, 9>{1, 2, 3, 0, 0, 0, 0, 0, 0} ||
        imaginary != std::array<float, 9>{0, -2, -3, 0, 0, 0, 0, 0, 0}) {
        std::fputs("FAIL: low-pass must preserve pass-band bins and zero both stop-band components\n", stderr);
        return 1;
    }

    for (double invalid : {0.0, -1.0, 24'000.0, 25'000.0,
                           std::numeric_limits<double>::infinity(),
                           std::numeric_limits<double>::quiet_NaN()}) {
        if (audioforge::first_low_pass_stop_bin(fft_size, sample_rate, invalid)) {
            std::fputs("FAIL: out-of-range or non-finite cutoff must be rejected\n", stderr);
            return 1;
        }
    }
    if (audioforge::first_low_pass_stop_bin(fft_size, 0, cutoff_hz) ||
        audioforge::first_low_pass_stop_bin(24, sample_rate, cutoff_hz)) {
        std::fputs("FAIL: invalid spectrum geometry must be rejected\n", stderr);
        return 1;
    }

    std::puts("Spectral low-pass bin checks passed");
    return 0;
}
