cmake_minimum_required(VERSION 3.26)

# Keep the app and both native libraries on the same deployment baseline.
set(CMAKE_OSX_DEPLOYMENT_TARGET 14.0)
project(AudioForgeStudio LANGUAGES C CXX OBJCXX Swift)

include(CTest)
find_package(nlohmann_json CONFIG REQUIRED)

find_package(PkgConfig QUIET)
if(PkgConfig_FOUND)
    pkg_check_modules(FLAC QUIET IMPORTED_TARGET flac)
endif()
if(NOT TARGET PkgConfig::FLAC)
    find_path(FLAC_INCLUDE_DIR NAMES FLAC/stream_decoder.h
        HINTS "$ENV{HOMEBREW_PREFIX}" /opt/homebrew /usr/local
        PATH_SUFFIXES opt/flac/include include)
    find_library(FLAC_LIBRARY NAMES FLAC
        HINTS "$ENV{HOMEBREW_PREFIX}" /opt/homebrew /usr/local
        PATH_SUFFIXES opt/flac/lib lib)
    if(NOT FLAC_INCLUDE_DIR OR NOT FLAC_LIBRARY)
        message(FATAL_ERROR "libFLAC is required. Install it with Homebrew or provide pkg-config metadata.")
    endif()
    add_library(AudioForgeFLACPackage UNKNOWN IMPORTED)
    set_target_properties(AudioForgeFLACPackage PROPERTIES
        IMPORTED_LOCATION "${FLAC_LIBRARY}"
        INTERFACE_INCLUDE_DIRECTORIES "${FLAC_INCLUDE_DIR}")
    set(FLAC_TARGET AudioForgeFLACPackage)
else()
    set(FLAC_TARGET PkgConfig::FLAC)
endif()

set(SOURCE_CHECK_FLAC_DECODER_SOURCE "${CMAKE_CURRENT_BINARY_DIR}/source_check_flac_decoder.c")
file(WRITE "${SOURCE_CHECK_FLAC_DECODER_SOURCE}" [=[
#include <FLAC/format.h>
#include <FLAC/stream_decoder.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

typedef int32_t (*SourceCheckFLACPrepare)(void *, uint32_t, uint32_t, uint64_t);
typedef int32_t (*SourceCheckFLACReceive)(void *, const float *, uint32_t, uint32_t, uint64_t);
typedef int32_t (*SourceCheckFLACCancelled)(void *);

typedef struct {
    int descriptor;
    off_t size;
    off_t offset;
    uint64_t maximum_frames;
    uint64_t decoded_frames;
    uint32_t chunk_frames;
    uint32_t sample_rate;
    uint32_t channels;
    uint64_t stream_frames;
    int metadata_seen;
    void *context;
    SourceCheckFLACPrepare prepare;
    SourceCheckFLACReceive receive;
    SourceCheckFLACCancelled cancelled;
    int failed;
    int was_cancelled;
} SourceCheckFLACInput;

static FLAC__StreamDecoderReadStatus source_check_flac_read(
    const FLAC__StreamDecoder *decoder, FLAC__byte buffer[], size_t *bytes, void *client_data) {
    (void)decoder;
    SourceCheckFLACInput *input = client_data;
    if (input->cancelled(input->context)) {
        input->was_cancelled = 1;
        *bytes = 0;
        return FLAC__STREAM_DECODER_READ_STATUS_ABORT;
    }
    if (*bytes == 0) return FLAC__STREAM_DECODER_READ_STATUS_ABORT;
    off_t available = input->size - input->offset;
    if (available <= 0) {
        *bytes = 0;
        return FLAC__STREAM_DECODER_READ_STATUS_END_OF_STREAM;
    }
    size_t requested = *bytes;
    if ((uint64_t)available < requested) requested = (size_t)available;
    ssize_t count = pread(input->descriptor, buffer, requested, input->offset);
    if (count < 0) {
        input->failed = 1;
        *bytes = 0;
        return FLAC__STREAM_DECODER_READ_STATUS_ABORT;
    }
    if (count == 0) {
        *bytes = 0;
        return FLAC__STREAM_DECODER_READ_STATUS_END_OF_STREAM;
    }
    input->offset += count;
    *bytes = (size_t)count;
    return FLAC__STREAM_DECODER_READ_STATUS_CONTINUE;
}

static FLAC__StreamDecoderWriteStatus source_check_flac_write(
    const FLAC__StreamDecoder *decoder, const FLAC__Frame *frame,
    const FLAC__int32 * const buffer[], void *client_data) {
    (void)frame;
    SourceCheckFLACInput *input = client_data;
    uint32_t frames = FLAC__stream_decoder_get_blocksize(decoder);
    uint32_t channels = FLAC__stream_decoder_get_channels(decoder);
    uint32_t bits = FLAC__stream_decoder_get_bits_per_sample(decoder);
    if (frames == 0 || frames > 65535 || channels == 0 || channels > 8 || bits < 4 || bits > 32 ||
        input->decoded_frames + frames > input->maximum_frames ||
        channels != input->channels || FLAC__stream_decoder_get_sample_rate(decoder) != input->sample_rate) {
        input->failed = 1;
        return FLAC__STREAM_DECODER_WRITE_STATUS_ABORT;
    }
    float *chunk = malloc((size_t)input->chunk_frames * channels * sizeof(float));
    if (chunk == NULL) {
        input->failed = 1;
        return FLAC__STREAM_DECODER_WRITE_STATUS_ABORT;
    }
    for (uint32_t offset = 0; offset < frames;) {
        if (input->cancelled(input->context)) {
            input->was_cancelled = 1;
            free(chunk);
            return FLAC__STREAM_DECODER_WRITE_STATUS_ABORT;
        }
        uint32_t count = frames - offset;
        if (count > input->chunk_frames) count = input->chunk_frames;
        for (uint32_t frame_index = 0; frame_index < count; ++frame_index) {
            for (uint32_t channel = 0; channel < channels; ++channel) {
                chunk[(size_t)frame_index * channels + channel] =
                    ldexpf((float)buffer[channel][offset + frame_index], 1 - (int)bits);
            }
        }
        if (!input->receive(input->context, chunk, count, channels,
                input->decoded_frames + offset)) {
            input->was_cancelled = input->cancelled(input->context);
            input->failed = !input->was_cancelled;
            free(chunk);
            return FLAC__STREAM_DECODER_WRITE_STATUS_ABORT;
        }
        offset += count;
    }
    free(chunk);
    input->decoded_frames += frames;
    return FLAC__STREAM_DECODER_WRITE_STATUS_CONTINUE;
}

static void source_check_flac_error(const FLAC__StreamDecoder *decoder,
    FLAC__StreamDecoderErrorStatus status, void *client_data) {
    (void)decoder;
    (void)status;
    ((SourceCheckFLACInput *)client_data)->failed = 1;
}

static void source_check_flac_metadata(const FLAC__StreamDecoder *decoder,
    const FLAC__StreamMetadata *metadata, void *client_data) {
    (void)decoder;
    SourceCheckFLACInput *input = client_data;
    if (metadata->type != FLAC__METADATA_TYPE_STREAMINFO) return;
    const FLAC__StreamMetadata_StreamInfo *info = &metadata->data.stream_info;
    input->sample_rate = info->sample_rate;
    input->channels = info->channels;
    input->stream_frames = info->total_samples;
    input->metadata_seen = 1;
    if (input->sample_rate == 0 || input->sample_rate > 655350 || input->channels == 0 ||
        input->channels > 8 || input->stream_frames == 0 || input->stream_frames > input->maximum_frames ||
        !input->prepare(input->context, input->sample_rate, input->channels, input->stream_frames)) {
        input->failed = 1;
    }
}

const char *source_check_flac_decoder_version(void) { return FLAC__VERSION_STRING; }

int32_t source_check_flac_decode_fd(int32_t descriptor, uint64_t maximum_frames,
    uint32_t chunk_frames, void *context, SourceCheckFLACPrepare prepare,
    SourceCheckFLACReceive receive, SourceCheckFLACCancelled cancelled,
    uint32_t *sample_rate, uint32_t *channels, uint64_t *total_frames) {
    if (descriptor < 0 || maximum_frames == 0 || chunk_frames == 0 || context == NULL ||
        prepare == NULL || receive == NULL || cancelled == NULL || sample_rate == NULL ||
        channels == NULL || total_frames == NULL) return -1;
    struct stat file_stat;
    if (fstat(descriptor, &file_stat) != 0 || file_stat.st_size < 42) return -1;
    SourceCheckFLACInput input = {
        .descriptor = descriptor, .size = file_stat.st_size, .maximum_frames = maximum_frames,
        .chunk_frames = chunk_frames, .context = context, .prepare = prepare,
        .receive = receive, .cancelled = cancelled
    };
    FLAC__StreamDecoder *decoder = FLAC__stream_decoder_new();
    if (decoder == NULL) return -1;
    int32_t result = -1;
    FLAC__StreamDecoderInitStatus init = FLAC__stream_decoder_init_stream(
        decoder, source_check_flac_read, NULL, NULL, NULL, NULL,
        source_check_flac_write, source_check_flac_metadata, source_check_flac_error, &input);
    if (init != FLAC__STREAM_DECODER_INIT_STATUS_OK) goto cleanup;
    if (!FLAC__stream_decoder_process_until_end_of_metadata(decoder)) goto cleanup;
    if (!input.metadata_seen || input.failed) goto cleanup;
    if (!FLAC__stream_decoder_process_until_end_of_stream(decoder)) goto cleanup;
    if (input.failed || input.decoded_frames != input.stream_frames ||
        FLAC__stream_decoder_get_state(decoder) != FLAC__STREAM_DECODER_END_OF_STREAM) goto cleanup;
    *sample_rate = input.sample_rate;
    *channels = input.channels;
    *total_frames = input.decoded_frames;
    result = 0;
cleanup:
    if (input.was_cancelled || cancelled(context)) result = 1;
    FLAC__stream_decoder_finish(decoder);
    FLAC__stream_decoder_delete(decoder);
    return result;
}
]=])

add_library(AudioForgeFLACDecoder STATIC "${SOURCE_CHECK_FLAC_DECODER_SOURCE}")
target_link_libraries(AudioForgeFLACDecoder PUBLIC ${FLAC_TARGET})
target_link_libraries(AudioForgeFLACDecoder PUBLIC m)

add_library(AudioForgeEngine STATIC
    Engine/src/engine.cpp
    Engine/src/stft.cpp
)
target_compile_features(AudioForgeEngine PUBLIC cxx_std_20)
target_include_directories(AudioForgeEngine PUBLIC API)
target_link_libraries(AudioForgeEngine PUBLIC "-framework Accelerate")

add_library(AudioForgeDJLibrary STATIC
    DJLibrary/src/library.cpp
)
target_compile_features(AudioForgeDJLibrary PUBLIC cxx_std_20)
target_include_directories(AudioForgeDJLibrary PUBLIC DJLibrary/include)

add_library(AudioForgeProjectPersistence STATIC
    ProjectPersistence/src/project_store.cpp
)
target_compile_features(AudioForgeProjectPersistence PUBLIC cxx_std_20)
target_include_directories(AudioForgeProjectPersistence PUBLIC ProjectPersistence/include)
target_link_libraries(AudioForgeProjectPersistence PUBLIC nlohmann_json::nlohmann_json)
target_compile_definitions(AudioForgeProjectPersistence PRIVATE
    PROJECT_MANIFEST_SCHEMA_PATH="${CMAKE_SOURCE_DIR}/docs/project-manifest-v1.schema.json"
)

add_library(AudioForgeBridge STATIC
    Bridge/src/AudioForgeBridge.mm
)
target_include_directories(AudioForgeBridge PUBLIC Bridge/include)
target_include_directories(AudioForgeBridge PRIVATE API)
target_link_libraries(AudioForgeBridge PUBLIC AudioForgeEngine "-framework Foundation")
set_target_properties(AudioForgeBridge PROPERTIES OBJCXX_STANDARD 20 OBJCXX_STANDARD_REQUIRED ON)

add_executable(AudioForge MACOSX_BUNDLE
    App/AudioForgeApp.swift
    App/PlaybackController.swift
    App/PlaybackTimeline.swift
    App/RestorationEngineProcessor.swift
    App/RestorationHistory.swift
    App/RestorationPreview.swift
    App/RestorationWebHost.swift
    App/RestorationWebSession.swift
    App/RestorationWorkspaceView.swift
    App/SourceCheckView.swift
    App/SourceCheckMediaFolderAuthorization.swift
    Assets/AppIcon.icns
    App/AgentControlStatusDispatcher.swift
    AgentControl/AgentControlStatusEndpoint.swift
    AgentControl/AgentControlStatusRegistration.swift
    AgentControl/AgentControlLaunchConfiguration.swift
    AgentControl/AgentControlPeerIdentity.mm
)
set(RESTORATION_WEB_ASSETS
    App/RestorationWeb/index.html
    App/RestorationWeb/studio.css
    App/RestorationWeb/bridge.js
    App/RestorationWeb/restoration.js
    App/RestorationWeb/react.production.min.js
    App/RestorationWeb/react-dom.production.min.js
    App/RestorationWeb/REACT-LICENSE.txt
)
target_sources(AudioForge PRIVATE ${RESTORATION_WEB_ASSETS})
set_source_files_properties(${RESTORATION_WEB_ASSETS}
    PROPERTIES MACOSX_PACKAGE_LOCATION Resources/RestorationWeb
)
target_link_libraries(AudioForge PRIVATE AudioForgeBridge AudioForgeFLACDecoder "-framework Security" "-framework WebKit")
set_source_files_properties(AgentControl/AgentControlPeerIdentity.mm PROPERTIES COMPILE_FLAGS "-fobjc-arc")
set_target_properties(AudioForge PROPERTIES
    OUTPUT_NAME "Cross Music Editor"
    MACOSX_BUNDLE_BUNDLE_NAME "Cross Music Editor"
    MACOSX_BUNDLE_GUI_IDENTIFIER com.audioforge.studio
    XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER com.audioforge.studio
    XCODE_ATTRIBUTE_SWIFT_OBJC_BRIDGING_HEADER "${CMAKE_SOURCE_DIR}/App/AudioForge-Bridging-Header.h"
    XCODE_ATTRIBUTE_SWIFT_VERSION 5.0
    MACOSX_BUNDLE_INFO_PLIST "${CMAKE_SOURCE_DIR}/App/Info.plist.in"
)
set_source_files_properties(Assets/AppIcon.icns PROPERTIES MACOSX_PACKAGE_LOCATION Resources)
add_custom_command(TARGET AudioForge POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_BUNDLE_DIR:AudioForge>/Contents/Resources"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${CMAKE_SOURCE_DIR}/Assets/AppIcon.icns"
        "$<TARGET_BUNDLE_DIR:AudioForge>/Contents/Resources/AppIcon.icns"
    COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_BUNDLE_DIR:AudioForge>/Contents/Resources/RestorationWeb"
    COMMAND ${CMAKE_COMMAND} -E copy_directory
        "${CMAKE_SOURCE_DIR}/App/RestorationWeb"
        "$<TARGET_BUNDLE_DIR:AudioForge>/Contents/Resources/RestorationWeb"
)

add_executable(AudioForgeAgentControlLaunchAgent MACOSX_BUNDLE
    AgentControl/AgentControlLaunchAgent.swift
    AgentControl/AgentControlLaunchAgentMain.swift
    AgentControl/AgentControlLaunchConfiguration.swift
    AgentControl/AgentControlCommandRelay.swift
    AgentControl/AgentControlRequestTimeout.swift
    AgentControl/AgentControlPeerIdentity.mm
    AgentControl/AgentControlWireResponse.swift
)
target_link_libraries(AudioForgeAgentControlLaunchAgent PRIVATE "-framework Foundation" "-framework Security")
set_source_files_properties(AgentControl/AgentControlPeerIdentity.mm PROPERTIES COMPILE_FLAGS "-fobjc-arc")
set_target_properties(AudioForgeAgentControlLaunchAgent PROPERTIES
    MACOSX_BUNDLE_GUI_IDENTIFIER com.audioforge.studio.agent-control.launch-agent
    XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER com.audioforge.studio.agent-control.launch-agent
    XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "Apple Development"
    XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED YES
    XCODE_ATTRIBUTE_SWIFT_OBJC_BRIDGING_HEADER "${CMAKE_SOURCE_DIR}/AgentControl/LaunchAgent-Bridging-Header.h"
    XCODE_ATTRIBUTE_SWIFT_VERSION 5.0
)

if(BUILD_TESTING)
    add_executable(AudioForgeAgentControlLaunchConfigurationTests MACOSX_BUNDLE
        AgentControl/AgentControlLaunchConfiguration.swift
        AgentControl/AgentControlLaunchAgent.swift
        AgentControl/AgentControlCommandRelay.swift
        AgentControl/AgentControlRequestTimeout.swift
        AgentControl/AgentControlPeerIdentity.mm
        AgentControl/AgentControlWireResponse.swift
        AgentControl/AgentControlStatusEndpoint.swift
        AgentControl/AgentControlStatusRegistration.swift
        Tests/AgentControlStatusRelay/AgentControlTestLaunchdBootstrap.swift
        App/SourceCheckView.swift
        App/SourceCheckMediaFolderAuthorization.swift
        App/AgentControlStatusDispatcher.swift
        Tests/AgentControlStatusRelay/AgentControlStatusRoundTrip.swift
        Tests/AgentControlStatusRelay/agent_control_launch_configuration_test.swift
    )
    set_target_properties(AudioForgeAgentControlLaunchConfigurationTests PROPERTIES
        MACOSX_BUNDLE_GUI_IDENTIFIER com.audioforge.studio.agent-control-mcp
        XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER com.audioforge.studio.agent-control-mcp
        XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "Apple Development"
        XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED YES
    )

    add_executable(AudioForgeAgentControlStatusEndpointFixture MACOSX_BUNDLE
        AgentControl/AgentControlLaunchConfiguration.swift
        AgentControl/AgentControlPeerIdentity.mm
        AgentControl/AgentControlStatusEndpoint.swift
        AgentControl/AgentControlStatusRegistration.swift
        AgentControl/AgentControlWireResponse.swift
        App/SourceCheckView.swift
        App/SourceCheckMediaFolderAuthorization.swift
        App/AgentControlStatusDispatcher.swift
        Tests/AgentControlStatusRelay/AgentControlStatusEndpointFixture.swift
    )
    target_link_libraries(AudioForgeAgentControlStatusEndpointFixture PRIVATE
        AudioForgeFLACDecoder "-framework Foundation" "-framework Security" "-framework SwiftUI" "-framework AppKit"
    )
    target_include_directories(AudioForgeAgentControlStatusEndpointFixture PRIVATE AgentControl)
    target_compile_options(AudioForgeAgentControlStatusEndpointFixture PRIVATE
        "$<$<COMPILE_LANGUAGE:Swift>:-parse-as-library>"
    )
    set_target_properties(AudioForgeAgentControlStatusEndpointFixture PROPERTIES
        MACOSX_BUNDLE_GUI_IDENTIFIER com.audioforge.studio
        XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER com.audioforge.studio
        XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "Apple Development"
        XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED YES
        XCODE_ATTRIBUTE_SWIFT_OBJC_BRIDGING_HEADER "${CMAKE_SOURCE_DIR}/AgentControl/LaunchAgent-Bridging-Header.h"
        XCODE_ATTRIBUTE_SWIFT_VERSION 5.0
    )
    target_link_libraries(AudioForgeAgentControlLaunchConfigurationTests PRIVATE AudioForgeFLACDecoder "-framework Foundation" "-framework Security" "-framework SwiftUI" "-framework AppKit")
    target_include_directories(AudioForgeAgentControlLaunchConfigurationTests PRIVATE AgentControl)
    target_compile_options(AudioForgeAgentControlLaunchConfigurationTests PRIVATE
        "$<$<COMPILE_LANGUAGE:Swift>:-parse-as-library>"
    )
    set_target_properties(AudioForgeAgentControlLaunchConfigurationTests PROPERTIES
        XCODE_ATTRIBUTE_SWIFT_OBJC_BRIDGING_HEADER "${CMAKE_SOURCE_DIR}/AgentControl/LaunchAgent-Bridging-Header.h"
        XCODE_ATTRIBUTE_SWIFT_VERSION 5.0
    )
    add_test(NAME AudioForgeAgentControlLaunchConfigurationTests
        COMMAND AudioForgeAgentControlLaunchConfigurationTests
            "$<TARGET_FILE:AudioForgeAgentControlLaunchAgent>"
            "$<TARGET_FILE:AudioForgeAgentControlStatusEndpointFixture>"
    )
    add_dependencies(AudioForgeAgentControlLaunchConfigurationTests
        AudioForgeAgentControlLaunchAgent AudioForgeAgentControlStatusEndpointFixture
    )

    add_executable(AudioForgeSourceCheckTests
        App/SourceCheckView.swift
        App/SourceCheckMediaFolderAuthorization.swift
        App/AgentControlStatusDispatcher.swift
        Tests/SourceCheck/source_check_test.swift
    )
    target_link_libraries(AudioForgeSourceCheckTests PRIVATE AudioForgeFLACDecoder "-framework SwiftUI" "-framework AppKit" "-framework AVFoundation")
    target_compile_options(AudioForgeSourceCheckTests PRIVATE -parse-as-library)
    add_test(NAME AudioForgeSourceCheckTests COMMAND AudioForgeSourceCheckTests)

    add_executable(AudioForgePlaybackTimelineTests
        App/PlaybackTimeline.swift
        Tests/Playback/playback_timeline_test.swift
    )
    target_compile_options(AudioForgePlaybackTimelineTests PRIVATE -parse-as-library)
    add_test(NAME AudioForgePlaybackTimelineTests COMMAND AudioForgePlaybackTimelineTests)

    add_executable(AudioForgePlaybackControllerTests
        App/PlaybackController.swift
        App/PlaybackTimeline.swift
        Tests/Playback/playback_controller_test.swift
    )
    target_link_libraries(AudioForgePlaybackControllerTests PRIVATE "-framework AVFoundation")
    target_compile_options(AudioForgePlaybackControllerTests PRIVATE -parse-as-library)
    add_test(NAME AudioForgePlaybackControllerTests COMMAND AudioForgePlaybackControllerTests)

    add_executable(AudioForgeRestorationTests
        App/RestorationEngineProcessor.swift
        App/RestorationHistory.swift
        App/RestorationPreview.swift
        App/RestorationWebSession.swift
        Tests/Restoration/restoration_test.swift
    )
    target_link_libraries(AudioForgeRestorationTests PRIVATE AudioForgeBridge "-framework AVFoundation")
    target_compile_options(AudioForgeRestorationTests PRIVATE -parse-as-library)
    set_target_properties(AudioForgeRestorationTests PROPERTIES
        XCODE_ATTRIBUTE_SWIFT_OBJC_BRIDGING_HEADER "${CMAKE_SOURCE_DIR}/Tests/Restoration/Restoration-Bridging-Header.h"
        XCODE_ATTRIBUTE_SWIFT_VERSION 5.0
    )
    add_test(NAME AudioForgeRestorationTests COMMAND AudioForgeRestorationTests)

    add_executable(AudioForgeDJLibraryTests
        Tests/DJLibrary/library_boundary_smoke_test.cpp
    )
    target_link_libraries(AudioForgeDJLibraryTests PRIVATE AudioForgeDJLibrary)
    add_test(NAME AudioForgeDJLibraryTests COMMAND AudioForgeDJLibraryTests)

    add_executable(AudioForgeEngineTests
        Tests/Engine/engine_api_smoke_test.c
    )
    target_link_libraries(AudioForgeEngineTests PRIVATE AudioForgeEngine)
    add_test(NAME AudioForgeEngineTests COMMAND AudioForgeEngineTests)

    add_executable(AudioForgeDSPTests
        Tests/DSP/gain_quality_safety_test.cpp
    )
    target_link_libraries(AudioForgeDSPTests PRIVATE AudioForgeEngine)
    add_test(NAME AudioForgeDSPTests COMMAND AudioForgeDSPTests)

    add_executable(AudioForgeSTFTTests
        Tests/DSP/stft_ola_test.cpp
    )
    target_link_libraries(AudioForgeSTFTTests PRIVATE AudioForgeEngine)
    add_test(NAME AudioForgeSTFTTests COMMAND AudioForgeSTFTTests)

    add_executable(AudioForgeSpectralLowPassTests Tests/DSP/spectral_low_pass_test.cpp)
    target_compile_features(AudioForgeSpectralLowPassTests PRIVATE cxx_std_20)
    target_include_directories(AudioForgeSpectralLowPassTests PRIVATE API Engine/include)
    add_test(NAME AudioForgeSpectralLowPassTests COMMAND AudioForgeSpectralLowPassTests)

    add_executable(AudioForgeBridgeTests
        Tests/Bridge/bridge_smoke_test.mm
    )
    target_link_libraries(AudioForgeBridgeTests PRIVATE AudioForgeBridge)
    add_test(NAME AudioForgeBridgeTests COMMAND AudioForgeBridgeTests)

    add_executable(AudioForgeProjectPersistenceTests
        Tests/ProjectPersistence/project_store_test.cpp
    )
    target_link_libraries(AudioForgeProjectPersistenceTests PRIVATE AudioForgeProjectPersistence)
    target_compile_features(AudioForgeProjectPersistenceTests PRIVATE cxx_std_20)
    target_compile_definitions(AudioForgeProjectPersistenceTests PRIVATE
        PROJECT_MANIFEST_FIXTURE="${CMAKE_SOURCE_DIR}/TestFixtures/project_manifest_v1.json"
    )
    add_test(NAME AudioForgeProjectPersistenceTests COMMAND AudioForgeProjectPersistenceTests)

    set_tests_properties(AudioForgeEngineTests AudioForgeBridgeTests
        PROPERTIES LABELS "api-contract"
    )
endif()
