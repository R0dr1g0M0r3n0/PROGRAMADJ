#import "AudioForgeBridge.h"

#include "audioforge/engine.h"
#include "../../Engine/include/audioforge/spectral_low_pass.hpp"
#include "audioforge/stft.h"

#include <algorithm>
#include <cmath>
#include <vector>

NSErrorDomain const AudioForgeBridgeErrorDomain =
    @"com.audioforge.bridge.error";

@implementation AudioForgeBridgeCancellationToken {
    AudioForgeCancellationToken _token;
}

- (instancetype)init {
    self = [super init];
    if (self != nil) {
        _token = AudioForgeCancellationToken AUDIOFORGE_CANCELLATION_TOKEN_INIT;
    }
    return self;
}

- (void)cancel {
    (void)audioforge_cancellation_token_cancel(&_token);
}

- (BOOL)isCancelled {
    int32_t cancelled = 0;
    if (audioforge_cancellation_token_is_cancelled(&_token, &cancelled) !=
        AUDIOFORGE_STATUS_OK) {
        return NO;
    }
    return cancelled != 0;
}

@end

@implementation AudioForgeBridgeProgress

- (nullable instancetype)initWithCompletedUnits:(uint64_t)completedUnits
                                      totalUnits:(uint64_t)totalUnits {
    if (completedUnits > totalUnits) {
        return nil;
    }
    self = [super init];
    if (self != nil) {
        _completedUnits = completedUnits;
        _totalUnits = totalUnits;
    }
    return self;
}

@end

@implementation AudioForgeBridgeTimeTransform {
    AudioForgeTimeTransform _transform;
}

- (nullable instancetype)initWithSourceStartFrame:(uint64_t)sourceStartFrame
                                  sourceFrameCount:(uint64_t)sourceFrameCount
                                   outputStartFrame:(uint64_t)outputStartFrame
                                  outputFrameCount:(uint64_t)outputFrameCount {
    if (sourceFrameCount == 0 || outputFrameCount == 0 ||
        sourceStartFrame > UINT64_MAX - sourceFrameCount ||
        outputStartFrame > UINT64_MAX - outputFrameCount) {
        return nil;
    }
    self = [super init];
    if (self != nil) {
        _sourceStartFrame = sourceStartFrame;
        _sourceFrameCount = sourceFrameCount;
        _outputStartFrame = outputStartFrame;
        _outputFrameCount = outputFrameCount;
        _transform = (AudioForgeTimeTransform){
            AUDIOFORGE_TIME_TRANSFORM_STRUCT_SIZE,
            0,
            sourceStartFrame,
            sourceFrameCount,
            outputStartFrame,
            outputFrameCount,
        };
    }
    return self;
}

- (BOOL)mapSourceFrame:(uint64_t)sourceFrame
           outputFrame:(uint64_t *)outputFrame {
    return audioforge_time_transform_map_source_frame(
               &_transform, sourceFrame, outputFrame) == AUDIOFORGE_STATUS_OK;
}

@end

@interface AudioForgeBridgeState ()

- (instancetype)initWithEngineVersion:(NSString *)engineVersion
                           engineReady:(BOOL)engineReady
                   processingSupported:(BOOL)processingSupported
                         projectLoaded:(BOOL)projectLoaded
    NS_DESIGNATED_INITIALIZER;

@end

@interface AudioForgeBridgeAnalysis ()
- (instancetype)initWithFrameStarts:(NSArray<NSNumber *> *)frameStarts
                      frequenciesHz:(NSArray<NSNumber *> *)frequenciesHz
                         magnitudes:(NSArray<NSNumber *> *)magnitudes
                      waveformPeaks:(NSArray<NSNumber *> *)waveformPeaks
              waveformTimesSeconds:(NSArray<NSNumber *> *)waveformTimesSeconds
                    sourceFrameCount:(uint64_t)sourceFrameCount
                          sampleRate:(uint32_t)sampleRate
                             fftSize:(uint32_t)fftSize
                             hopSize:(uint32_t)hopSize
                  analysisFrameCount:(uint32_t)analysisFrameCount
                            binCount:(uint32_t)binCount;
@end

@implementation AudioForgeBridgeAnalysis
- (instancetype)initWithFrameStarts:(NSArray<NSNumber *> *)frameStarts
                      frequenciesHz:(NSArray<NSNumber *> *)frequenciesHz
                         magnitudes:(NSArray<NSNumber *> *)magnitudes
                      waveformPeaks:(NSArray<NSNumber *> *)waveformPeaks
              waveformTimesSeconds:(NSArray<NSNumber *> *)waveformTimesSeconds
                    sourceFrameCount:(uint64_t)sourceFrameCount
                          sampleRate:(uint32_t)sampleRate
                             fftSize:(uint32_t)fftSize
                             hopSize:(uint32_t)hopSize
                  analysisFrameCount:(uint32_t)analysisFrameCount
                            binCount:(uint32_t)binCount {
    self = [super init];
    if (self != nil) {
        _frameStarts = [frameStarts copy];
        _frequenciesHz = [frequenciesHz copy];
        _magnitudes = [magnitudes copy];
        _waveformPeaks = [waveformPeaks copy];
        _waveformTimesSeconds = [waveformTimesSeconds copy];
        _sourceFrameCount = sourceFrameCount;
        _sampleRate = sampleRate;
        _fftSize = fftSize;
        _hopSize = hopSize;
        _analysisFrameCount = analysisFrameCount;
        _binCount = binCount;
    }
    return self;
}
@end

@implementation AudioForgeBridgeState

- (instancetype)initWithEngineVersion:(NSString *)engineVersion
                           engineReady:(BOOL)engineReady
                   processingSupported:(BOOL)processingSupported
                         projectLoaded:(BOOL)projectLoaded {
    self = [super init];
    if (self != nil) {
        _engineVersion = [engineVersion copy];
        _engineReady = engineReady;
        _processingSupported = processingSupported;
        _projectLoaded = projectLoaded;
    }
    return self;
}

@end

@implementation AudioForgeBridge

+ (NSString *)engineVersion {
    AudioForgeVersion version = audioforge_engine_get_version();
    return [NSString stringWithFormat:@"%u.%u.%u", version.major, version.minor,
                                      version.patch];
}

+ (AudioForgeBridgeState *)currentState {
    AudioForgeEngine *engine = nullptr;
    const AudioForgeStatus engineStatus = audioforge_engine_create(&engine);
    audioforge_engine_destroy(engine);

    AudioForgeProcessRequest request = AUDIOFORGE_PROCESS_REQUEST_INIT;
    AudioForgeProcessResult result = AUDIOFORGE_PROCESS_RESULT_INIT;
    AudioForgeError error = AUDIOFORGE_ERROR_INIT;
    const AudioForgeStatus processingStatus =
        audioforge_engine_process(&request, &result, &error);

    return [[AudioForgeBridgeState alloc]
        initWithEngineVersion:[self engineVersion]
                  engineReady:engineStatus == AUDIOFORGE_STATUS_OK
          processingSupported:processingStatus == AUDIOFORGE_STATUS_OK &&
                               result.status == AUDIOFORGE_STATUS_OK
                projectLoaded:NO];
}

+ (BOOL)supportsEngineAPIMajor:(uint32_t)major
                        minor:(uint32_t)minor
                        patch:(uint32_t)patch {
    const AudioForgeVersion version = audioforge_engine_get_version();
    return major == version.major && minor == version.minor &&
           patch == version.patch;
}

+ (NSError *)errorForEngineErrorCode:(AudioForgeBridgeErrorCode)code {
    NSString *description = @"Unknown engine error.";
    switch (code) {
        case AudioForgeBridgeErrorCodeInvalidArgument:
            description = @"The engine request contains invalid arguments.";
            break;
        case AudioForgeBridgeErrorCodeVersionMismatch:
            description = @"The engine API version is not supported.";
            break;
        case AudioForgeBridgeErrorCodeUnsupportedProcessing:
            description = @"Audio processing is not implemented yet.";
            break;
        case AudioForgeBridgeErrorCodeInvalidCancellationToken:
            description = @"The cancellation token is invalid.";
            break;
        case AudioForgeBridgeErrorCodeInvalidTimeTransform:
            description = @"The time transform is invalid.";
            break;
        case AudioForgeBridgeErrorCodeAnalysisFailed:
            description = @"Audio analysis failed or exceeds the supported work limit.";
            break;
        case AudioForgeBridgeErrorCodeOutOfMemory:
            description = @"The engine could not allocate memory for this request.";
            break;
        case AudioForgeBridgeErrorCodeSpectralOperationFailed:
            description = @"The spectral operation aborted or produced non-finite values.";
            break;
    }
    return [NSError errorWithDomain:AudioForgeBridgeErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey : description}];
}

+ (nullable AudioForgeBridgeAnalysis *)analyzeSamples:(NSData *)samples
                                          frameCount:(uint64_t)frameCount
                                         channelCount:(uint32_t)channelCount
                                          sampleRate:(uint32_t)sampleRate
                                         channelIndex:(uint32_t)channelIndex
                                              fftSize:(uint32_t)fftSize
                                              hopSize:(uint32_t)hopSize
                                  waveformBucketCount:(uint32_t)waveformBucketCount
                                                error:(NSError **)error {
    if (error != nullptr) *error = nil;
    if (samples == nil || fftSize < 2 || fftSize > AUDIOFORGE_ANALYSIS_MAX_FFT_SIZE ||
        (fftSize & (fftSize - 1)) != 0 || hopSize == 0 ||
        waveformBucketCount == 0 || waveformBucketCount > 4096 ||
        channelCount == 0 || frameCount > UINT64_MAX / channelCount ||
        frameCount * channelCount > SIZE_MAX / sizeof(float) ||
        samples.length != (NSUInteger)(frameCount * channelCount * sizeof(float))) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }

    const float *sampleBytes = static_cast<const float *>(samples.bytes);
    AudioForgeAudioBuffer source = AUDIOFORGE_AUDIO_BUFFER_INIT;
    source.channel_count = channelCount;
    source.sample_rate = sampleRate;
    source.frame_count = frameCount;
    source.samples = sampleBytes;
    if (audioforge_audio_buffer_validate(&source) != AUDIOFORGE_STATUS_OK ||
        channelIndex >= channelCount || frameCount < fftSize) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }

    const uint32_t binCount = fftSize / 2 + 1;
    const uint64_t operationsPerWindow = (uint64_t)binCount * fftSize;
    const uint64_t maxWindows = AUDIOFORGE_ANALYSIS_MAX_DFT_OPERATIONS /
                                operationsPerWindow;
    const uint64_t analysisFrameCount = std::min<uint64_t>(
        30, std::min<uint64_t>(maxWindows, 1 + (frameCount - fftSize) / hopSize));
    if (analysisFrameCount == 0) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeAnalysisFailed];
        return nil;
    }

    std::vector<float> frequencies(binCount);
    std::vector<float> windowMagnitudes(binCount);
    uint64_t localFrameStart = 0;
    NSMutableArray<NSNumber *> *frameStarts = [NSMutableArray arrayWithCapacity:
        (NSUInteger)analysisFrameCount];
    NSMutableArray<NSNumber *> *frequencyValues = [NSMutableArray arrayWithCapacity:binCount];
    NSMutableArray<NSNumber *> *magnitudeValues = [NSMutableArray arrayWithCapacity:
        (NSUInteger)(analysisFrameCount * binCount)];
    NSMutableArray<NSNumber *> *waveformPeaks = [NSMutableArray arrayWithCapacity:
        waveformBucketCount];
    NSMutableArray<NSNumber *> *waveformTimesSeconds = [NSMutableArray arrayWithCapacity:
        waveformBucketCount];

    for (uint64_t index = 0; index < analysisFrameCount; ++index) {
        const uint64_t lastStart = frameCount - fftSize;
        const uint64_t start = analysisFrameCount == 1 ? 0 :
            (uint64_t)((long double)index * lastStart / (analysisFrameCount - 1));
        AudioForgeAudioBuffer window = source;
        window.frame_count = fftSize;
        window.samples = sampleBytes + start * channelCount;
        AudioForgeAnalysisRequest request = AUDIOFORGE_ANALYSIS_REQUEST_INIT;
        request.input = &window;
        request.channel_index = channelIndex;
        request.fft_size = fftSize;
        request.hop_size = hopSize;
        request.output_magnitudes = windowMagnitudes.data();
        request.magnitude_capacity = windowMagnitudes.size();
        request.output_frame_starts = &localFrameStart;
        request.frame_start_capacity = 1;
        request.output_frequencies_hz = frequencies.data();
        request.frequency_capacity = frequencies.size();
        AudioForgeAnalysisResult result = AUDIOFORGE_ANALYSIS_RESULT_INIT;
        if (audioforge_engine_analyze(&request, &result) != AUDIOFORGE_STATUS_OK ||
            result.frame_count != 1 || result.bin_count != binCount) {
            if (error != nullptr) *error = [self errorForEngineErrorCode:
                AudioForgeBridgeErrorCodeAnalysisFailed];
            return nil;
        }
        [frameStarts addObject:@(start)];
        for (uint32_t bin = 0; bin < binCount; ++bin) {
            if (index == 0) [frequencyValues addObject:@(frequencies[bin])];
            [magnitudeValues addObject:@(windowMagnitudes[bin])];
        }
    }

    for (uint32_t bucket = 0; bucket < waveformBucketCount; ++bucket) {
        const uint64_t begin = (uint64_t)bucket * frameCount / waveformBucketCount;
        const uint64_t end = std::max<uint64_t>(begin + 1,
            (uint64_t)(bucket + 1) * frameCount / waveformBucketCount);
        float peak = 0.0f;
        for (uint64_t frame = begin; frame < std::min<uint64_t>(end, frameCount); ++frame) {
            const float value = std::fabs(sampleBytes[frame * channelCount + channelIndex]);
            if (!std::isfinite(value)) {
                if (error != nullptr) *error = [self errorForEngineErrorCode:
                    AudioForgeBridgeErrorCodeInvalidArgument];
                return nil;
            }
            peak = std::max(peak, value);
        }
        [waveformPeaks addObject:@(peak)];
        const long double centerFrame = ((long double)begin + end) / 2.0L;
        [waveformTimesSeconds addObject:@((double)(centerFrame / sampleRate))];
    }

    return [[AudioForgeBridgeAnalysis alloc]
        initWithFrameStarts:frameStarts frequenciesHz:frequencyValues
        magnitudes:magnitudeValues waveformPeaks:waveformPeaks
        waveformTimesSeconds:waveformTimesSeconds
        sourceFrameCount:frameCount sampleRate:sampleRate fftSize:fftSize
        hopSize:hopSize analysisFrameCount:(uint32_t)analysisFrameCount
        binCount:binCount];
}

+ (nullable NSData *)drawSamples:(NSData *)interleavedSamples
                       frameCount:(uint64_t)frameCount
                      channelCount:(uint32_t)channelCount
                       sampleRate:(uint32_t)sampleRate
                     channelIndex:(uint32_t)channelIndex
                       startFrame:(uint64_t)startFrame
                     drawnSamples:(NSData *)drawnSamples
                            error:(NSError **)error {
    if (error != nullptr) *error = nil;
    if (interleavedSamples == nil || drawnSamples == nil || channelCount == 0 ||
        frameCount > UINT64_MAX / channelCount ||
        frameCount * channelCount > SIZE_MAX / sizeof(float) ||
        interleavedSamples.length != static_cast<NSUInteger>(
            frameCount * channelCount * sizeof(float)) ||
        startFrame >= frameCount || channelIndex >= channelCount ||
        (drawnSamples.length % sizeof(float)) != 0) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }

    const uint64_t drawnSampleCount = drawnSamples.length / sizeof(float);
    if (drawnSampleCount == 0 || drawnSampleCount > frameCount - startFrame) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }

    AudioForgeAudioBuffer source = AUDIOFORGE_AUDIO_BUFFER_INIT;
    source.channel_count = channelCount;
    source.sample_rate = sampleRate;
    source.frame_count = frameCount;
    source.samples = static_cast<const float *>(interleavedSamples.bytes);
    NSMutableData *result = [NSMutableData dataWithLength:interleavedSamples.length];
    if (result == nil) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }

    AudioForgeAudioBufferOutput output = AUDIOFORGE_AUDIO_BUFFER_OUTPUT_INIT;
    output.channel_count = channelCount;
    output.sample_rate = sampleRate;
    output.frame_capacity = frameCount;
    output.samples = static_cast<float *>(result.mutableBytes);
    const AudioForgeStatus status = audioforge_sample_edit_draw(
        &source, startFrame, startFrame + drawnSampleCount, channelIndex,
        static_cast<const float *>(drawnSamples.bytes), drawnSampleCount,
        &output);
    if (status != AUDIOFORGE_STATUS_OK || output.frame_count != frameCount) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }
    return [result copy];
}

+ (nullable NSData *)applyGainToSamples:(NSData *)interleavedSamples
                             frameCount:(uint64_t)frameCount
                           channelCount:(uint32_t)channelCount
                             sampleRate:(uint32_t)sampleRate
                                   gain:(float)gain
                                  error:(NSError **)error {
    if (error != nullptr) *error = nil;
    if (interleavedSamples == nil || channelCount == 0 ||
        frameCount > UINT64_MAX / channelCount ||
        frameCount * channelCount > SIZE_MAX / sizeof(float) ||
        interleavedSamples.length != static_cast<NSUInteger>(
            frameCount * channelCount * sizeof(float))) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }

    AudioForgeAudioBuffer source = AUDIOFORGE_AUDIO_BUFFER_INIT;
    source.channel_count = channelCount;
    source.sample_rate = sampleRate;
    source.frame_count = frameCount;
    source.samples = static_cast<const float *>(interleavedSamples.bytes);
    NSMutableData *result = [NSMutableData dataWithLength:interleavedSamples.length];
    if (result == nil) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }

    AudioForgeAudioBufferOutput output = AUDIOFORGE_AUDIO_BUFFER_OUTPUT_INIT;
    output.channel_count = channelCount;
    output.sample_rate = sampleRate;
    output.frame_capacity = frameCount;
    output.samples = static_cast<float *>(result.mutableBytes);
    const AudioForgeStatus status = audioforge_gain_apply(&source, gain, &output);
    if (status != AUDIOFORGE_STATUS_OK || output.frame_count != frameCount) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }
    return [result copy];
}

namespace {

struct AudioForgeBridgeSpectrumContext {
    __unsafe_unretained AudioForgeBridgeSpectrumBlock block;
    bool invoked;
};

int32_t AudioForgeBridgeSpectrumTrampoline(float *real, float *imaginary,
                                           uint32_t binCount, uint32_t channelIndex,
                                           uint64_t frameIndex, void *context) {
    auto *spectrum = static_cast<AudioForgeBridgeSpectrumContext *>(context);
    spectrum->invoked = true;
    return spectrum->block(real, imaginary, binCount, channelIndex, frameIndex) ? 0 : 1;
}

}  // namespace

+ (nullable NSData *)processSTFTSamples:(NSData *)interleavedSamples
                             frameCount:(uint64_t)frameCount
                           channelCount:(uint32_t)channelCount
                             sampleRate:(uint32_t)sampleRate
                                fftSize:(uint32_t)fftSize
                                overlap:(uint32_t)overlap
                          spectrumBlock:(AudioForgeBridgeSpectrumBlock)spectrumBlock
                                  error:(NSError **)error {
    if (error != nullptr) *error = nil;
    if (interleavedSamples == nil || channelCount == 0 || overlap == 0 ||
        fftSize % overlap != 0 ||
        frameCount > UINT64_MAX / channelCount ||
        frameCount * channelCount > SIZE_MAX / sizeof(float) ||
        interleavedSamples.length != static_cast<NSUInteger>(
            frameCount * channelCount * sizeof(float))) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }

    AudioForgeAudioBuffer source = AUDIOFORGE_AUDIO_BUFFER_INIT;
    source.channel_count = channelCount;
    source.sample_rate = sampleRate;
    source.frame_count = frameCount;
    source.samples = static_cast<const float *>(interleavedSamples.bytes);
    NSMutableData *result = [NSMutableData dataWithLength:interleavedSamples.length];
    if (result == nil) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeOutOfMemory];
        return nil;
    }

    AudioForgeAudioBufferOutput output = AUDIOFORGE_AUDIO_BUFFER_OUTPUT_INIT;
    output.channel_count = channelCount;
    output.sample_rate = sampleRate;
    output.frame_capacity = frameCount;
    output.samples = static_cast<float *>(result.mutableBytes);

    AudioForgeBridgeSpectrumContext spectrum{spectrumBlock, false};
    AudioForgeSTFTRequest request = AUDIOFORGE_STFT_REQUEST_INIT;
    request.input = &source;
    request.output = &output;
    request.fft_size = fftSize;
    request.hop_size = fftSize / overlap;
    if (spectrumBlock != nil) {
        request.spectrum_callback = AudioForgeBridgeSpectrumTrampoline;
        request.callback_context = &spectrum;
    }
    const AudioForgeStatus status = audioforge_stft_process(&request);
    if (status == AUDIOFORGE_STATUS_OK && output.frame_count == frameCount) {
        return [result copy];
    }
    AudioForgeBridgeErrorCode code = AudioForgeBridgeErrorCodeInvalidArgument;
    if (status == AUDIOFORGE_STATUS_OUT_OF_MEMORY) {
        code = AudioForgeBridgeErrorCodeOutOfMemory;
    } else if (spectrum.invoked) {
        // Parameters and input are validated before the first callback, so a
        // failure after it can only come from the spectral operation.
        code = AudioForgeBridgeErrorCodeSpectralOperationFailed;
    }
    if (error != nullptr) *error = [self errorForEngineErrorCode:code];
    return nil;
}

+ (nullable NSData *)processLowPassSTFTSamples:(NSData *)interleavedSamples
                                    frameCount:(uint64_t)frameCount
                                  channelCount:(uint32_t)channelCount
                                    sampleRate:(uint32_t)sampleRate
                                       fftSize:(uint32_t)fftSize
                                       overlap:(uint32_t)overlap
                                      cutoffHz:(double)cutoffHz
                                         error:(NSError **)error {
    const auto stopBin = audioforge::first_low_pass_stop_bin(fftSize, sampleRate, cutoffHz);
    if (!stopBin) {
        if (error != nullptr) *error = [self errorForEngineErrorCode:
            AudioForgeBridgeErrorCodeInvalidArgument];
        return nil;
    }

    const uint32_t firstStopBin = *stopBin;
    return [self processSTFTSamples:interleavedSamples
                         frameCount:frameCount
                       channelCount:channelCount
                         sampleRate:sampleRate
                            fftSize:fftSize
                            overlap:overlap
                      spectrumBlock:^BOOL(float *real, float *imaginary, uint32_t binCount,
                                          uint32_t, uint64_t) {
        audioforge::zero_low_pass_stop_bins(real, imaginary, binCount, firstStopBin);
        return YES;
    } error:error];
}

@end
