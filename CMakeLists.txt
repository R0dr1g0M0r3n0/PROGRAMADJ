cmake_minimum_required(VERSION 3.26)

# Keep the app and both native libraries on the same deployment baseline.
set(CMAKE_OSX_DEPLOYMENT_TARGET 14.0)
project(AudioForgeStudio LANGUAGES C CXX OBJCXX Swift)

include(CTest)
find_package(nlohmann_json CONFIG REQUIRED)

add_library(AudioForgeEngine STATIC
    Engine/src/engine.cpp
)
target_compile_features(AudioForgeEngine PUBLIC cxx_std_20)
target_include_directories(AudioForgeEngine PUBLIC API)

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

add_executable(AudioForge MACOSX_BUNDLE
    App/AudioForgeApp.swift
    App/PlaybackController.swift
    App/PlaybackTimeline.swift
    App/SourceCheckView.swift
    App/SourceCheckMediaFolderAuthorization.swift
    Assets/AppIcon.icns
    App/AgentControlStatusDispatcher.swift
    AgentControl/AgentControlStatusEndpoint.swift
    AgentControl/AgentControlStatusRegistration.swift
    AgentControl/AgentControlLaunchConfiguration.swift
    AgentControl/AgentControlPeerIdentity.mm
)
target_link_libraries(AudioForge PRIVATE AudioForgeBridge "-framework Security")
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
        "-framework Foundation" "-framework Security" "-framework SwiftUI" "-framework AppKit"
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
    target_link_libraries(AudioForgeAgentControlLaunchConfigurationTests PRIVATE "-framework Foundation" "-framework Security" "-framework SwiftUI" "-framework AppKit")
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
    target_link_libraries(AudioForgeSourceCheckTests PRIVATE "-framework SwiftUI" "-framework AppKit" "-framework AVFoundation")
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
