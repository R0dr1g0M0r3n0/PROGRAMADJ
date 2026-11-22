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
};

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

@end

NS_ASSUME_NONNULL_END
