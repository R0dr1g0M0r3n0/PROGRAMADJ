#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSErrorDomain const AudioForgeBridgeErrorDomain;

typedef NS_ENUM(NSInteger, AudioForgeBridgeErrorCode) {
    AudioForgeBridgeErrorCodeInvalidArgument = 1,
    AudioForgeBridgeErrorCodeVersionMismatch = 2,
    AudioForgeBridgeErrorCodeUnsupportedProcessing = 3,
    AudioForgeBridgeErrorCodeInvalidCancellationToken = 4,
    AudioForgeBridgeErrorCodeInvalidTimeTransform = 5,
    AudioForgeBridgeErrorCodeAnalysisFailed = 6,
    AudioForgeBridgeErrorCodeOutOfMemory = 7,
    AudioForgeBridgeErrorCodeSpectralOperationFailed = 8,
};

/// Per-frame spectral operation for STFT processing. `real` and `imaginary`
/// hold bins 0..fftSize/2 (`binCount` = fftSize/2 + 1) of the unnormalized DFT
/// of one Hann-windowed frame and may be edited in place. Called synchronously
/// on the caller's thread; the pointers must not be retained, and the block
/// must not throw. Return NO to abort processing.
typedef BOOL (^AudioForgeBridgeSpectrumBlock)(float *real,
                                              float *imaginary,
                                              uint32_t binCount,
                                              uint32_t channelIndex,
                                              uint64_t frameIndex);

@interface AudioForgeBridgeAnalysis : NSObject

@property(nonatomic, copy, readonly) NSArray<NSNumber *> *frameStarts;
@property(nonatomic, copy, readonly) NSArray<NSNumber *> *frequenciesHz;
@property(nonatomic, copy, readonly) NSArray<NSNumber *> *magnitudes;
@property(nonatomic, copy, readonly) NSArray<NSNumber *> *waveformPeaks;
@property(nonatomic, copy, readonly) NSArray<NSNumber *> *waveformTimesSeconds;
@property(nonatomic, readonly) uint64_t sourceFrameCount;
@property(nonatomic, readonly) uint32_t sampleRate;
@property(nonatomic, readonly) uint32_t fftSize;
@property(nonatomic, readonly) uint32_t hopSize;
@property(nonatomic, readonly) uint32_t analysisFrameCount;
@property(nonatomic, readonly) uint32_t binCount;

- (instancetype)init NS_UNAVAILABLE;

@end

@interface AudioForgeBridgeCancellationToken : NSObject

@property(nonatomic, readonly, getter=isCancelled) BOOL cancelled;
- (void)cancel;

@end

@interface AudioForgeBridgeProgress : NSObject

@property(nonatomic, readonly) uint64_t completedUnits;
@property(nonatomic, readonly) uint64_t totalUnits;

- (nullable instancetype)initWithCompletedUnits:(uint64_t)completedUnits
                                      totalUnits:(uint64_t)totalUnits
    NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@end

@interface AudioForgeBridgeTimeTransform : NSObject

@property(nonatomic, readonly) uint64_t sourceStartFrame;
@property(nonatomic, readonly) uint64_t sourceFrameCount;
@property(nonatomic, readonly) uint64_t outputStartFrame;
@property(nonatomic, readonly) uint64_t outputFrameCount;

- (nullable instancetype)initWithSourceStartFrame:(uint64_t)sourceStartFrame
                                  sourceFrameCount:(uint64_t)sourceFrameCount
                                   outputStartFrame:(uint64_t)outputStartFrame
                                  outputFrameCount:(uint64_t)outputFrameCount
    NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
- (BOOL)mapSourceFrame:(uint64_t)sourceFrame
           outputFrame:(uint64_t * _Nullable)outputFrame;

@end

@interface AudioForgeBridgeState : NSObject

@property(nonatomic, copy, readonly) NSString *engineVersion;
@property(nonatomic, readonly, getter=isEngineReady) BOOL engineReady;
@property(nonatomic, readonly, getter=isProcessingSupported) BOOL processingSupported;
@property(nonatomic, readonly, getter=isProjectLoaded) BOOL projectLoaded;

- (instancetype)init NS_UNAVAILABLE;

@end

@interface AudioForgeBridge : NSObject

+ (NSString *)engineVersion;
+ (AudioForgeBridgeState *)currentState;
+ (BOOL)supportsEngineAPIMajor:(uint32_t)major
                        minor:(uint32_t)minor
                        patch:(uint32_t)patch;
+ (NSError *)errorForEngineErrorCode:(AudioForgeBridgeErrorCode)code;
+ (nullable AudioForgeBridgeAnalysis *)analyzeSamples:(NSData *)samples
                                          frameCount:(uint64_t)frameCount
                                         channelCount:(uint32_t)channelCount
                                          sampleRate:(uint32_t)sampleRate
                                         channelIndex:(uint32_t)channelIndex
                                              fftSize:(uint32_t)fftSize
                                              hopSize:(uint32_t)hopSize
                                  waveformBucketCount:(uint32_t)waveformBucketCount
                                                error:(NSError * _Nullable * _Nullable)error;
+ (nullable NSData *)drawSamples:(NSData *)interleavedSamples
                       frameCount:(uint64_t)frameCount
                      channelCount:(uint32_t)channelCount
                       sampleRate:(uint32_t)sampleRate
                     channelIndex:(uint32_t)channelIndex
                       startFrame:(uint64_t)startFrame
                     drawnSamples:(NSData *)drawnSamples
                            error:(NSError * _Nullable * _Nullable)error;
/// Multiplies every interleaved float sample by a finite linear gain through
/// the Engine and returns a new buffer. The input is never modified or retained.
+ (nullable NSData *)applyGainToSamples:(NSData *)interleavedSamples
                             frameCount:(uint64_t)frameCount
                           channelCount:(uint32_t)channelCount
                             sampleRate:(uint32_t)sampleRate
                                   gain:(float)gain
                                  error:(NSError * _Nullable * _Nullable)error;
/// Runs Engine STFT analysis and weighted overlap-add resynthesis over a copy
/// of interleaved float samples and returns a new buffer of the same length.
/// `overlap` is fftSize / hop (4, 8 or 16); fftSize is a power of two in
/// 16...16384. With a nil `spectrumBlock` the result reproduces the input
/// within float rounding. The input is never modified or retained. Errors:
/// InvalidArgument for invalid parameters or non-finite input, OutOfMemory,
/// and SpectralOperationFailed when the block aborts or yields non-finite bins.
+ (nullable NSData *)processSTFTSamples:(NSData *)interleavedSamples
                             frameCount:(uint64_t)frameCount
                           channelCount:(uint32_t)channelCount
                             sampleRate:(uint32_t)sampleRate
                                fftSize:(uint32_t)fftSize
                                overlap:(uint32_t)overlap
                          spectrumBlock:(nullable NS_NOESCAPE AudioForgeBridgeSpectrumBlock)spectrumBlock
                                  error:(NSError * _Nullable * _Nullable)error;

/// Uses the same STFT path, zeroing bins strictly above cutoffHz in each channel.
/// cutoffHz must be finite, positive and below Nyquist.
+ (nullable NSData *)processLowPassSTFTSamples:(NSData *)interleavedSamples
                                    frameCount:(uint64_t)frameCount
                                  channelCount:(uint32_t)channelCount
                                    sampleRate:(uint32_t)sampleRate
                                       fftSize:(uint32_t)fftSize
                                       overlap:(uint32_t)overlap
                                      cutoffHz:(double)cutoffHz
                                         error:(NSError * _Nullable * _Nullable)error;

@end

NS_ASSUME_NONNULL_END
