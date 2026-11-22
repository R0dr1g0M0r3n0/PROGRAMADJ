#import <Foundation/Foundation.h>
#import "AudioForgeBridge.h"

#include "audioforge/engine.h"

#include <stdio.h>
#include <stdlib.h>
#include <math.h>

int main(void) {
    @autoreleasepool {
        NSString* version = [AudioForgeBridge engineVersion];
        if (![version isEqualToString:@"1.0.0"]) {
            fprintf(stderr, "FAIL: expected engine version 1.0.0, got %s\n",
                    version == nil ? "nil" : version.UTF8String);
            return EXIT_FAILURE;
        }

        if (![AudioForgeBridge supportsEngineAPIMajor:1 minor:0 patch:0] ||
            [AudioForgeBridge supportsEngineAPIMajor:2 minor:0 patch:0]) {
            fprintf(stderr, "FAIL: bridge API version compatibility mapping\n");
            return EXIT_FAILURE;
        }

        AudioForgeEngine *engine = NULL;
        const AudioForgeStatus engineStatus = audioforge_engine_create(&engine);
        audioforge_engine_destroy(engine);

        AudioForgeProcessRequest processRequest = AUDIOFORGE_PROCESS_REQUEST_INIT;
        AudioForgeProcessResult processResult = AUDIOFORGE_PROCESS_RESULT_INIT;
        AudioForgeError processError = AUDIOFORGE_ERROR_INIT;
        const AudioForgeStatus processStatus = audioforge_engine_process(
            &processRequest, &processResult, &processError);

        AudioForgeBridgeState *state = [AudioForgeBridge currentState];
        if (state == nil ||
            ![state.engineVersion isEqualToString:version] ||
            state.engineReady != (engineStatus == AUDIOFORGE_STATUS_OK) ||
            state.processingSupported !=
                (processStatus == AUDIOFORGE_STATUS_OK &&
                 processResult.status == AUDIOFORGE_STATUS_OK) ||
            state.projectLoaded) {
            fprintf(stderr, "FAIL: typed bridge state snapshot contract\n");
            return EXIT_FAILURE;
        }

        NSError *unsupportedError = [AudioForgeBridge
            errorForEngineErrorCode:AudioForgeBridgeErrorCodeUnsupportedProcessing];
        if (![unsupportedError.domain isEqualToString:AudioForgeBridgeErrorDomain] ||
            unsupportedError.code != AudioForgeBridgeErrorCodeUnsupportedProcessing ||
            ![unsupportedError.localizedDescription
                containsString:@"not implemented"]) {
            fprintf(stderr, "FAIL: bridge error mapping\n");
            return EXIT_FAILURE;
        }

        AudioForgeBridgeCancellationToken *token =
            [[AudioForgeBridgeCancellationToken alloc] init];
        if (token.isCancelled) {
            fprintf(stderr, "FAIL: new bridge token starts pending\n");
            return EXIT_FAILURE;
        }
        [token cancel];
        [token cancel];
        if (!token.isCancelled) {
            fprintf(stderr, "FAIL: bridge cancellation token state\n");
            return EXIT_FAILURE;
        }

        AudioForgeBridgeProgress *progress =
            [[AudioForgeBridgeProgress alloc] initWithCompletedUnits:3
                                                           totalUnits:5];
        AudioForgeBridgeProgress *invalidProgress =
            [[AudioForgeBridgeProgress alloc] initWithCompletedUnits:6
                                                           totalUnits:5];
        if (progress.completedUnits != 3 || progress.totalUnits != 5 ||
            invalidProgress != nil) {
            fprintf(stderr, "FAIL: bridge progress snapshot contract\n");
            return EXIT_FAILURE;
        }

        AudioForgeBridgeTimeTransform *transform =
            [[AudioForgeBridgeTimeTransform alloc] initWithSourceStartFrame:10
                                                             sourceFrameCount:100
                                                              outputStartFrame:200
                                                             outputFrameCount:50];
        uint64_t outputFrame = 0;
        if (transform == nil ||
            ![transform mapSourceFrame:35 outputFrame:&outputFrame] ||
            outputFrame != 212 ||
            [transform mapSourceFrame:110 outputFrame:&outputFrame]) {
            fprintf(stderr, "FAIL: bridge time transform mapping\n");
            return EXIT_FAILURE;
        }

        const uint32_t sampleRate = 8192;
        const uint64_t frameCount = 4096;
        NSMutableData *toneData = [NSMutableData
            dataWithLength:(NSUInteger)(frameCount * sizeof(float))];
        float *toneSamples = (float *)toneData.mutableBytes;
        for (uint64_t frame = 0; frame < frameCount; ++frame) {
            toneSamples[frame] = (float)sin(2.0 * 3.14159265358979323846 *
                                            512.0 * frame / sampleRate);
        }
        NSError *analysisError = nil;
        AudioForgeBridgeAnalysis *analysis = [AudioForgeBridge
            analyzeSamples:toneData
                frameCount:frameCount
               channelCount:1
                sampleRate:sampleRate
               channelIndex:0
                    fftSize:256
                    hopSize:128
        waveformBucketCount:30
                      error:&analysisError];
        if (analysis == nil || analysisError != nil ||
            analysis.frameStarts.count != analysis.analysisFrameCount ||
            analysis.frequenciesHz.count != 129 ||
            analysis.magnitudes.count != analysis.analysisFrameCount * 129 ||
            analysis.waveformPeaks.count != 30 ||
            analysis.waveformTimesSeconds.count != 30 ||
            fabs(analysis.waveformTimesSeconds[0].doubleValue -
                 (68.0 / sampleRate)) > 1e-12 ||
            fabs(analysis.waveformTimesSeconds[1].doubleValue -
                 (204.5 / sampleRate)) > 1e-12 ||
            fabs(analysis.waveformTimesSeconds[29].doubleValue -
                 (4027.5 / sampleRate)) > 1e-12 ||
            fabs(analysis.frequenciesHz[16].doubleValue - 512.0) > 0.001 ||
            analysis.frameStarts[1].unsignedLongLongValue != 132 ||
            analysis.waveformPeaks[0].floatValue < 0.9f ||
            fabs(analysis.waveformPeaks[0].floatValue -
                 analysis.magnitudes[16].floatValue) < 0.1f) {
            fprintf(stderr, "FAIL: calibrated analysis and sample waveform bridge (analysis=%p error=%s frames=%lu bins=%lu mags=%lu freq16=%.3f frame1=%llu peak0=%.3f mag16=%.3f)\n",
                    analysis, analysisError.localizedDescription.UTF8String,
                    (unsigned long)analysis.analysisFrameCount,
                    (unsigned long)analysis.frequenciesHz.count,
                    (unsigned long)analysis.magnitudes.count,
                    analysis.frequenciesHz[16].doubleValue,
                    analysis.frameStarts[1].unsignedLongLongValue,
                    analysis.waveformPeaks[0].floatValue,
                    analysis.magnitudes[16].floatValue);
            return EXIT_FAILURE;
        }

        analysisError = nil;
        if ([AudioForgeBridge analyzeSamples:toneData
                                  frameCount:frameCount
                                 channelCount:1
                                  sampleRate:sampleRate
                                 channelIndex:0
                                      fftSize:3
                                      hopSize:128
                          waveformBucketCount:30
                                        error:&analysisError] != nil ||
            analysisError == nil) {
            fprintf(stderr, "FAIL: invalid analysis request must fail honestly\n");
            return EXIT_FAILURE;
        }

        const float stereoSource[] = {0.1f, -0.1f, 0.2f, -0.2f,
                                      0.3f, -0.3f, 0.4f, -0.4f};
        const float strokeValues[] = {-0.75f, 0.5f};
        NSData *stereoData = [NSData dataWithBytes:stereoSource
                                             length:sizeof(stereoSource)];
        NSData *strokeData = [NSData dataWithBytes:strokeValues
                                             length:sizeof(strokeValues)];
        NSError *drawError = nil;
        NSData *drawnData = [AudioForgeBridge
            drawSamples:stereoData
             frameCount:4
            channelCount:2
             sampleRate:48000
           channelIndex:1
             startFrame:1
          drawnSamples:strokeData
                 error:&drawError];
        const float *drawn = (const float *)drawnData.bytes;
        if (drawnData == nil || drawError != nil ||
            drawnData.length != sizeof(stereoSource) ||
            drawn[0] != 0.1f || drawn[1] != -0.1f ||
            drawn[2] != 0.2f || drawn[3] != -0.75f ||
            drawn[4] != 0.3f || drawn[5] != 0.5f ||
            drawn[6] != 0.4f || drawn[7] != -0.4f ||
            stereoSource[3] != -0.2f || stereoSource[5] != -0.3f) {
            fprintf(stderr, "FAIL: Draw bridge must target selected channel and preserve source\n");
            return EXIT_FAILURE;
        }

        const float invalidStroke[] = {NAN, 0.25f};
        NSData *invalidStrokeData = [NSData dataWithBytes:invalidStroke
                                                   length:sizeof(invalidStroke)];
        drawError = nil;
        if ([AudioForgeBridge drawSamples:stereoData
                               frameCount:4
                              channelCount:2
                               sampleRate:48000
                             channelIndex:1
                               startFrame:1
                            drawnSamples:invalidStrokeData
                                   error:&drawError] != nil ||
            drawError == nil || stereoSource[3] != -0.2f) {
            fprintf(stderr, "FAIL: invalid Draw bridge input must fail without source mutation\n");
            return EXIT_FAILURE;
        }
    }
    return EXIT_SUCCESS;
}
