import AppKit
import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

private struct AnalysisPresentation: Sendable {
    let title: String
    let sourceURL: URL
    let sourceFrameCount: UInt64
    let sampleRate: UInt32
    let fftSize: UInt32
    let frameStarts: [Double]
    let frequenciesHz: [Double]
    let magnitudes: [Float]
    let waveformPeaks: [Float]
    let waveformTimesSeconds: [Double]

    var duration: Double { Double(sourceFrameCount) / Double(sampleRate) }
    var nyquist: Double { Double(sampleRate) / 2 }
}

private struct SamplePCMWindow: Sendable {
    let startFrame: UInt64
    let sampleRate: Double
    let channelCount: Int
    let samples: [Float]

    var frameCount: UInt64 { UInt64(samples.count / channelCount) }
    var endFrame: UInt64 { startFrame + frameCount }

    func sample(at frame: UInt64, channel: Int) -> Float? {
        guard frame >= startFrame, frame < endFrame, channel >= 0,
              channel < channelCount else { return nil }
        let index = Int(frame - startFrame) * channelCount + channel
        return samples.indices.contains(index) ? samples[index] : nil
    }
}

@main
struct AudioForgeApp: App {
    @NSApplicationDelegateAdaptor(AudioForgeApplicationDelegate.self) private var applicationDelegate
    @StateObject private var sourceCheckStateOwner: SourceCheckStateOwner
    @StateObject private var agentControlStatusRegistrationOwner: AgentControlStatusRegistrationOwner

    init() {
        if let iconURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let icon = NSImage(contentsOf: iconURL) {
            NSApplication.shared.applicationIconImage = icon
        }

        let sourceCheckStateOwner = SourceCheckStateOwner()
        _sourceCheckStateOwner = StateObject(wrappedValue: sourceCheckStateOwner)
        let registration = AgentControlStatusRegistration(
            dispatcher: AgentControlStatusDispatcher(stateOwner: sourceCheckStateOwner)
        )
        _agentControlStatusRegistrationOwner = StateObject(
            wrappedValue: AgentControlStatusRegistrationOwner(registration: registration)
        )
    }

    var body: some Scene {
        WindowGroup("Cross Music Editor") {
            AnalysisWorkbench(sourceCheckStateOwner: sourceCheckStateOwner)
                .frame(minWidth: 1280, minHeight: 820)
        }
    }
}

private final class AudioForgeApplicationDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let iconURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
              let icon = NSImage(contentsOf: iconURL) else { return }
        NSApplication.shared.applicationIconImage = icon
    }
}

private struct AnalysisWorkbench: View {
    @StateObject private var playback = PlaybackController()
    @ObservedObject private var sourceCheckStateOwner: SourceCheckStateOwner
    @State private var navigation = AnalysisWorkbenchNavigationState()
    @State private var workspace: CrossMusicWorkspace = .restoration
    @State private var presentation: AnalysisPresentation?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var zoom = 1.0
    @State private var importerPresented = false
    @State private var sampleWindow: SamplePCMWindow?
    @State private var workingSampleWindow: SamplePCMWindow?
    @State private var selectedDrawChannel = 0
    @State private var drawStroke: SampleDrawStroke?
    @State private var drawPatches = SampleDrawPatchStore()
    @State private var sampleWindowViewportState = SampleWindowViewportState()
    @State private var hoveredSampleFrame: UInt64?
    @State private var sampleWindowRequestID: UUID?
    @State private var analysisRequestGeneration = AnalysisRequestGeneration()

    init(sourceCheckStateOwner: SourceCheckStateOwner) {
        self.sourceCheckStateOwner = sourceCheckStateOwner
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(Color.white.opacity(0.08))
            switch workspace {
            case .sourceCheck:
                HStack(spacing: 0) {
                    sourceCheckExplorer
                    Divider().overlay(Color.white.opacity(0.08))
                    SourceCheckView(stateOwner: sourceCheckStateOwner)
                }
            case .restoration:
                RestorationWebHost(workspace: $workspace)
            }
        }
        .background(Color(red: 0.055, green: 0.071, blue: 0.09))
        .foregroundStyle(Color.white.opacity(0.92))
        .fileImporter(isPresented: $importerPresented, allowedContentTypes: [.audio], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                load(url)
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(40))
                playback.refreshPosition()
            }
        }
        .onChange(of: zoom) { _, _ in
            if let presentation { loadSampleWindow(presentation) }
        }
        .onChange(of: playback.currentTime) { _, _ in
            guard sampleWindowRequestID == nil,
                  let presentation,
                  let sampleWindow,
                  let timeline = PlaybackTimeline(frameCount: playback.sourceFrameCount, sampleRate: Double(presentation.sampleRate)) else { return }
            let frame = timeline.frame(at: playback.currentTime)
            if frame < sampleWindow.startFrame || frame >= sampleWindow.endFrame {
                loadSampleWindow(presentation)
            }
        }
    }

    private var sourceCheckExplorer: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("EXPLORADOR").font(.system(size: 10, weight: .bold)).tracking(1)
                .foregroundStyle(.white.opacity(0.58))
            Text("EDITORES ABIERTOS").font(.system(size: 9, weight: .bold)).foregroundStyle(.white.opacity(0.5))
            Label("Source Check", systemImage: "waveform.path")
                .font(.system(size: 11, weight: .semibold)).foregroundStyle(.cyan)
            Divider().overlay(Color.white.opacity(0.08))
            Text("BIBLIOTECA DE EJEMPLO").font(.system(size: 9, weight: .bold)).foregroundStyle(.white.opacity(0.5))
            ForEach(SourceCheckFolder.allCases) { folder in
                Button {
                    sourceCheckStateOwner.selectSyntheticFolder(folder)
                } label: {
                    Label(folder.label, systemImage: folder.symbol)
                        .font(.system(size: 11))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 5).padding(.horizontal, 6)
                        .background(sourceCheckStateOwner.stateStore.selectedSyntheticFolder == folder ? Color.cyan.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 4))
                }
                .buttonStyle(.plain)
                .accessibilityValue(sourceCheckStateOwner.stateStore.selectedSyntheticFolder == folder ? "Seleccionada" : "No seleccionada")
            }
            Divider().overlay(Color.white.opacity(0.08))
            Text("ARCHIVOS").font(.system(size: 9, weight: .bold)).foregroundStyle(.white.opacity(0.5))
            TextField("Buscar archivos", text: Binding(
                get: { sourceCheckStateOwner.stateStore.searchQuery },
                set: { sourceCheckStateOwner.setSearchQuery($0) }
            )).textFieldStyle(.roundedBorder).accessibilityLabel("Buscar archivos")
            ScrollView {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(sourceCheckStateOwner.stateStore.visibleAuthorizedMedia(), id: \.id) { media in
                        Button {
                            sourceCheckStateOwner.selectAuthorizedMedia(media)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(media.name).lineLimit(1)
                                Text("Autorizado · sin analizar").font(.system(size: 9)).foregroundStyle(.secondary)
                            }.frame(maxWidth: .infinity, alignment: .leading).padding(5)
                                .background(sourceCheckStateOwner.stateStore.selectedAuthorizedMediaID == media.id ? Color.cyan.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 4))
                        }.buttonStyle(.plain)
                            .accessibilityLabel("\(media.name), autorizado, sin analizar")
                            .accessibilityValue(sourceCheckStateOwner.stateStore.selectedAuthorizedMediaID == media.id ? "Seleccionado" : "No seleccionado")
                    }
                    Text("EJEMPLOS SINTÉTICOS").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary).padding(.top, 5)
                    ForEach(sourceCheckStateOwner.stateStore.visibleSyntheticTracks()) { track in
                        Button {
                            var state = sourceCheckStateOwner.stateStore
                            state.selectSyntheticTrack(id: track.id)
                            sourceCheckStateOwner.replaceStateStore(state)
                        } label: {
                            Text(track.id).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading).padding(5)
                                .background(sourceCheckStateOwner.stateStore.selectedSyntheticTrackID == track.id ? Color.cyan.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 4))
                        }.buttonStyle(.plain).accessibilityLabel("\(track.id), ejemplo sintético")
                    }
                }.font(.system(size: 10))
            }
            Text("Carpetas sintéticas · solo demostración")
                .font(.system(size: 10)).foregroundStyle(.white.opacity(0.5))
        }
        .padding(12).frame(width: SourceCheckLayout.librarySidebarWidth)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(Color.black.opacity(0.22))
        .accessibilityLabel("Biblioteca de Source Check")
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "waveform.path.ecg")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.cyan)
            VStack(alignment: .leading, spacing: 3) {
            Text(workspace.label.uppercased()).font(.system(size: 11, weight: .bold, design: .rounded)).tracking(1.5)
                Text(presentation?.title ?? "Cross Music Editor")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.66))
                    .lineLimit(1)
            }
            HStack(spacing: 4) {
                ForEach(CrossMusicWorkspace.allCases) { option in
                    workspaceButton(for: option)
                }
            }
            .padding(3)
            .background(Color.black.opacity(0.26), in: RoundedRectangle(cornerRadius: 7))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Workspace")
            Spacer()
            if workspace == .sourceCheck {
                HStack(spacing: 3) {
                    ForEach(SourceCheckMode.allCases) { mode in
                        Button { sourceCheckStateOwner.selectMode(mode) } label: {
                            Text(mode.label)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(sourceCheckStateOwner.stateStore.mode == mode ? Color.black : Color.white)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(sourceCheckStateOwner.stateStore.mode == mode ? Color.cyan : Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 4))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(mode.label)
                        .accessibilityAddTraits(sourceCheckStateOwner.stateStore.mode == mode ? .isSelected : [])
                    }
                }
                .padding(3)
                .fixedSize()
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Modo de Source Check")
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }

    private func workspaceButton(for option: CrossMusicWorkspace) -> some View {
        let isSelected = workspace == option

        return Button {
            workspace = option
        } label: {
            Text(option.label)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(isSelected ? Color.cyan : Color.white.opacity(0.68))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isSelected ? Color.cyan.opacity(0.12) : Color.white.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(isSelected ? Color.cyan : Color.white.opacity(0.12), lineWidth: isSelected ? 1.5 : 1)
                )
                .shadow(color: isSelected ? Color.cyan.opacity(0.45) : .clear, radius: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func analysisContent(_ data: AnalysisPresentation) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("SPECTRAL OVERVIEW")
                        .font(.system(size: 11, weight: .bold, design: .rounded)).tracking(1.4)
                        .foregroundStyle(.white.opacity(0.56))
                    Text("\(String(format: "%d", Int(data.sampleRate))) Hz  ·  \(data.fftSize)-point DFT  ·  \(data.frameStarts.count) sampled windows")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.7))
                    Text("Analysis covers the first \(timeLabel(data.duration)); playback spans \(timeLabel(playback.duration)).")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.5))
                }
                Spacer()
                HStack(spacing: 8) {
                    Button { zoom = max(1, zoom / 1.5) } label: { Image(systemName: "minus.magnifyingglass") }
                    Button { zoom = min(8192, zoom * 1.5) } label: { Image(systemName: "plus.magnifyingglass") }
                }
                .buttonStyle(.bordered)
                .help("Zoom the time range")
            }

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    axisLabel("TIME", width: 48)
                    VStack(spacing: 4) {
                        waveformCanvas(data)
                            .frame(height: 68)
                        timeAxis(data)
                    }
                }
                .frame(height: 90)
                .padding(.bottom, 10)

                HStack(spacing: 10) {
                    frequencyAxis(data.nyquist)
                    spectrogramCanvas(data)
                }
                .frame(height: 320)
            }

            HStack(spacing: 12) {
                Text("POSITION").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.2).foregroundStyle(.white.opacity(0.55))
                Slider(value: Binding(get: { playback.currentTime }, set: { playback.seek(to: $0) }), in: 0...max(playback.duration, 0.001))
                    .accessibilityLabel("Full-track playback position")
                Text(timeLabel(playback.currentTime)).font(.system(size: 11, design: .monospaced)).frame(width: 72, alignment: .trailing)
            }
            .tint(.cyan)
            transportControls
            if let sampleWindow {
                HStack(spacing: 12) {
                    Text("DRAW TARGET")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(.white.opacity(0.55))
                    Picker("Draw channel", selection: $selectedDrawChannel) {
                        ForEach(0..<sampleWindow.channelCount, id: \.self) { channel in
                            Text(channelLabel(channel, channelCount: sampleWindow.channelCount))
                                .tag(channel)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 300)
                    .accessibilityLabel("Selected Draw channel")
                    .onChange(of: selectedDrawChannel) { _, _ in drawStroke = nil }
                }
            }
            Group {
                if let sampleWindow, let workingSampleWindow {
                    Text("Real PCM · \(channelLabel(selectedDrawChannel, channelCount: sampleWindow.channelCount)) selected · frames \(sampleWindow.startFrame)–\(sampleWindow.endFrame - 1) · \(workingSampleWindow.frameCount) working frames. Drag vertically to Draw; source audio is read-only.")
                } else {
                    Text("Waveform is a peak envelope. Zoom in to inspect real PCM samples in a bounded visible window. Spectrum uses \(data.frameStarts.count) bounded DFT windows.")
                }
            }
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.53))
        }
        .padding(24)
    }

    private func playbackErrorBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .accessibilityHidden(true)
            Text(message)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(Color.orange)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.orange.opacity(0.3), lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Playback error: \(message)")
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }

    private var transportControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Button { playback.isPlaying ? playback.pause() : playback.play() } label: {
                    Label(playback.isPlaying ? "Pause" : "Play", systemImage: playback.isPlaying ? "pause.fill" : "play.fill")
                }
                .keyboardShortcut(.space, modifiers: [])
                .accessibilityLabel(playback.isPlaying ? "Pause playback" : "Play audio")
                .disabled(playback.sourceName == nil)
                Button { playback.cancel() } label: {
                    Label("Stop", systemImage: "stop.fill")
                }
                .accessibilityLabel("Stop playback")
                .disabled(playback.sourceName == nil || !playback.isPlaying)
                Button { playback.auditionSelection() } label: {
                    Label("Audition selection", systemImage: "scope")
                }
                .accessibilityHint("Plays only the selected timeline range")
                .disabled(playback.sourceName == nil)
                Spacer()
                Text(playback.sourceName ?? "No playback source")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            HStack(spacing: 10) {
                Text("IN").font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(.white.opacity(0.55))
                Slider(value: Binding(get: { playback.selectionStart }, set: { playback.setSelectionStart($0) }), in: 0...max(playback.duration, 0.001))
                    .accessibilityLabel("Selection start")
                Text(timeLabel(playback.selectionStart)).font(.system(size: 10, design: .monospaced)).frame(width: 64, alignment: .trailing)
                Text("OUT").font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(.white.opacity(0.55))
                Slider(value: Binding(get: { playback.selectionEnd }, set: { playback.setSelectionEnd($0) }), in: 0...max(playback.duration, 0.001))
                    .accessibilityLabel("Selection end")
                Text(timeLabel(playback.selectionEnd)).font(.system(size: 10, design: .monospaced)).frame(width: 64, alignment: .trailing)
            }
            .tint(.orange)
        }
        .buttonStyle(.bordered)
        .padding(.top, 4)
    }

    private func waveformCanvas(_ data: AnalysisPresentation) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .topTrailing) {
                Canvas { context, size in
                    let mid = size.height / 2
                    var center = Path()
                    center.move(to: CGPoint(x: 0, y: mid))
                    center.addLine(to: CGPoint(x: size.width, y: mid))
                    context.stroke(center, with: .color(.white.opacity(0.12)), lineWidth: 1)
                    let (start, visibleDuration) = visibleRange(data)
                    if let workingSampleWindow,
                       sampleWindowViewportState.canRenderCachedWindow,
                       let requestedRange = sampleWindowViewportState.requestedRange,
                       let sourceTimeline = PlaybackTimeline(frameCount: playback.sourceFrameCount, sampleRate: Double(data.sampleRate)),
                       let viewport = SampleViewport(frameCount: sourceTimeline.frameCount, startFrame: requestedRange.startFrame, endFrame: requestedRange.endFrame) {
                        var samplesPath = Path()
                        for frame in requestedRange.startFrame..<requestedRange.endFrame {
                            guard let sample = workingSampleWindow.sample(at: frame, channel: selectedDrawChannel) else { continue }
                            guard let x = viewport.pixelX(forFrame: frame, width: Double(size.width)) else { continue }
                            guard let displayY = SampleAmplitudeTransform.yPosition(for: sample, height: Double(size.height)) else { continue }
                            let y = CGFloat(displayY)
                            if frame == requestedRange.startFrame { samplesPath.move(to: CGPoint(x: x, y: y)) }
                            else { samplesPath.addLine(to: CGPoint(x: x, y: y)) }
                        }
                        context.stroke(samplesPath, with: .color(Color.cyan.opacity(0.96)), lineWidth: 1.25)
                        for frame in requestedRange.startFrame..<requestedRange.endFrame {
                            guard let sample = workingSampleWindow.sample(at: frame, channel: selectedDrawChannel) else { continue }
                            guard let x = viewport.pixelX(forFrame: frame, width: Double(size.width)) else { continue }
                            guard let displayY = SampleAmplitudeTransform.yPosition(for: sample, height: Double(size.height)) else { continue }
                            let y = CGFloat(displayY)
                            var stem = Path()
                            stem.move(to: CGPoint(x: x, y: mid))
                            stem.addLine(to: CGPoint(x: x, y: y))
                            context.stroke(stem, with: .color(Color.cyan.opacity(0.45)), lineWidth: 0.75)
                        }
                    } else if !data.waveformPeaks.isEmpty {
                        var envelope = Path()
                        for (time, peak) in zip(data.waveformTimesSeconds, data.waveformPeaks) {
                            let x = (time - start) / visibleDuration * size.width
                            guard x >= 0, x <= size.width else { continue }
                            let amplitude = min(1, CGFloat(peak)) * size.height * 0.44
                            envelope.move(to: CGPoint(x: x, y: mid - amplitude))
                            envelope.addLine(to: CGPoint(x: x, y: mid + amplitude))
                        }
                        context.stroke(envelope, with: .color(Color.cyan.opacity(0.9)), lineWidth: 1)
                    }
                    let selectionLeft = max(0, (playback.selectionStart - start) / visibleDuration * size.width)
                    let selectionRight = min(size.width, (playback.selectionEnd - start) / visibleDuration * size.width)
                    if selectionRight > selectionLeft {
                        let selectionRect = CGRect(x: selectionLeft, y: 0, width: selectionRight - selectionLeft, height: size.height)
                        context.fill(Path(selectionRect), with: .color(Color.orange.opacity(0.12)))
                    }
                    drawPlayhead(in: &context, size: size, data: data, start: start, duration: visibleDuration)
                }
                if let hoveredSampleFrame, sampleWindowViewportState.canRenderCachedWindow {
                    Text("FRAME \(hoveredSampleFrame)")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 3)
                        .background(Color.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 3))
                        .padding(5)
                        .accessibilityLabel("Sample frame \(hoveredSampleFrame)")
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                guard sampleWindowViewportState.canRenderCachedWindow,
                      let requestedRange = sampleWindowViewportState.requestedRange,
                      let sampleWindow,
                      let timeline = PlaybackTimeline(frameCount: playback.sourceFrameCount, sampleRate: Double(sampleWindow.sampleRate)),
                      let viewport = SampleViewport(frameCount: timeline.frameCount, startFrame: requestedRange.startFrame, endFrame: requestedRange.endFrame) else {
                    hoveredSampleFrame = nil
                    return
                }
                switch phase {
                case .active(let location):
                    hoveredSampleFrame = viewport.frame(atPixelX: Double(location.x), width: Double(geometry.size.width))
                case .ended:
                    hoveredSampleFrame = nil
                }
            }
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                appendDrawPoint(value.location, size: geometry.size)
            }.onEnded { _ in
                drawStroke = nil
            })
        }
        .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityLabel("Sample waveform. When real PCM samples are visible, drag vertically to draw on the selected channel only.")
    }

    private func appendDrawPoint(_ location: CGPoint, size: CGSize) {
        guard let sourceWindow = sampleWindow,
              let sourceURL = presentation?.sourceURL,
              let workingWindow = workingSampleWindow,
              sampleWindowViewportState.canRenderCachedWindow,
              let requestedRange = sampleWindowViewportState.requestedRange,
              let viewport = SampleViewport(
                frameCount: playback.sourceFrameCount,
                startFrame: requestedRange.startFrame,
                endFrame: requestedRange.endFrame
              ) else { return }

        var stroke = drawStroke ?? SampleDrawStroke(viewport: viewport)
        guard stroke.append(
            pixelX: Double(location.x),
            y: Double(location.y),
            width: Double(size.width),
            height: Double(size.height)
        ), let segment = stroke.segment,
           segment.startFrame >= workingWindow.startFrame else { return }
        guard drawPatches.canRecord(
            sourceURL: sourceURL,
            startFrame: segment.startFrame,
            channelIndex: selectedDrawChannel,
            channelCount: workingWindow.channelCount,
            samples: segment.samples
        ) else {
            errorMessage = "Draw memory limit reached for this source; existing edits were preserved."
            return
        }
        drawStroke = stroke

        let localStartFrame = segment.startFrame - workingWindow.startFrame
        let sourceData = workingWindow.samples.withUnsafeBytes { Data($0) }
        let strokeData = segment.samples.withUnsafeBytes { Data($0) }
        let editedData: Data
        do {
            editedData = try AudioForgeBridge.drawSamples(
                sourceData,
                frameCount: workingWindow.frameCount,
                channelCount: UInt32(workingWindow.channelCount),
                sampleRate: UInt32(workingWindow.sampleRate),
                channelIndex: UInt32(selectedDrawChannel),
                startFrame: localStartFrame,
                drawnSamples: strokeData
            )
        } catch {
            errorMessage = "Draw could not be applied to the selected sample range: \(error.localizedDescription)"
            return
        }

        let editedSamples = editedData.withUnsafeBytes { bytes in
            Array(bytes.bindMemory(to: Float.self))
        }
        guard editedData.count == workingWindow.samples.count * MemoryLayout<Float>.size,
              editedSamples.count == sourceWindow.samples.count else {
            errorMessage = "Draw returned an incomplete working sample window."
            return
        }
        guard drawPatches.record(
            sourceURL: sourceURL,
            startFrame: segment.startFrame,
            channelIndex: selectedDrawChannel,
            channelCount: workingWindow.channelCount,
            samples: segment.samples
        ) else { return }
        workingSampleWindow = SamplePCMWindow(
            startFrame: workingWindow.startFrame,
            sampleRate: workingWindow.sampleRate,
            channelCount: workingWindow.channelCount,
            samples: editedSamples
        )
    }

    private func channelLabel(_ channel: Int, channelCount: Int) -> String {
        if channelCount == 2 {
            return channel == 0 ? "Left" : "Right"
        }
        return "Channel \(channel + 1)"
    }

    private func spectrogramCanvas(_ data: AnalysisPresentation) -> some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color.white.opacity(0.025)))
            guard data.frameStarts.count > 0, data.frequenciesHz.count > 1 else { return }
            let (start, visibleDuration) = visibleRange(data)
            let maxMagnitude = max(data.magnitudes.max() ?? 0, 0.000001)
            let columns = data.frameStarts.count
            let rows = data.frequenciesHz.count
            let columnWidth = max(1, size.width / CGFloat(columns))
            let rowHeight = size.height / CGFloat(rows)
            for column in 0..<columns {
                let x = (data.frameStarts[column] / Double(data.sampleRate) - start) / visibleDuration * size.width
                guard x > -columnWidth, x < size.width else { continue }
                for row in 0..<rows {
                    let magnitude = data.magnitudes[column * rows + row]
                    let strength = min(1, max(0, Double(magnitude / maxMagnitude)))
                    guard strength > 0.025 else { continue }
                    let hue = 0.56 - strength * 0.38
                    let color = Color(hue: hue, saturation: 0.82, brightness: 0.3 + strength * 0.7).opacity(0.18 + strength * 0.82)
                    let rect = CGRect(x: x, y: size.height - CGFloat(row + 1) * rowHeight, width: columnWidth + 1, height: rowHeight + 1)
                    context.fill(Path(rect), with: .color(color))
                }
            }
            drawPlayhead(in: &context, size: size, data: data, start: start, duration: visibleDuration)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .accessibilityLabel("Calibrated frequency spectrum over time. Analysis covers the first \(timeLabel(data.duration)) of \(timeLabel(playback.duration)) playback.")
    }

    private func frequencyAxis(_ nyquist: Double) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            ForEach((0...4).reversed(), id: \.self) { step in
                Text(frequencyLabel(nyquist * Double(step) / 4))
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.56))
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .frame(width: 48)
        .accessibilityLabel("Frequency axis from zero to Nyquist")
    }

    private func timeAxis(_ data: AnalysisPresentation) -> some View {
        let (start, duration) = visibleRange(data)
        return HStack {
            ForEach(0...4, id: \.self) { tick in
                Text(timeLabel(start + duration * Double(tick) / 4))
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
                if tick < 4 { Spacer(minLength: 0) }
            }
        }
        .accessibilityLabel("Time axis from \(timeLabel(start)) to \(timeLabel(start + duration))")
    }

    private func statePanel(title: String, detail: String, symbol: String) -> some View {
        VStack(spacing: 12) {
            if isLoading {
                ProgressView().controlSize(.regular).tint(.cyan)
            } else {
                Image(systemName: symbol).font(.system(size: 28, weight: .light)).foregroundStyle(.cyan.opacity(0.8))
            }
            Text(title).font(.system(size: 16, weight: .semibold))
            Text(detail).font(.system(size: 12)).foregroundStyle(.white.opacity(0.58)).multilineTextAlignment(.center).frame(maxWidth: 460)
            if errorMessage != nil {
                Button("Try another file") { importerPresented = true }.buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
    }

    private var footer: some View {
        HStack {
            Text("ENGINE API \(AudioForgeBridge.engineVersion())")
            Spacer()
            Text("FULL-SOURCE PLAYBACK · BOUNDED PCM SAMPLE VIEW")
        }
        .font(.system(size: 9, weight: .medium, design: .monospaced)).tracking(0.8)
        .foregroundStyle(.white.opacity(0.38))
        .padding(.horizontal, 24).padding(.vertical, 12)
        .background(Color.black.opacity(0.12))
    }

    private func axisLabel(_ value: String, width: CGFloat) -> some View {
        Text(value).font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1).foregroundStyle(.white.opacity(0.5)).frame(width: width)
    }

    private func drawPlayhead(in context: inout GraphicsContext, size: CGSize, data: AnalysisPresentation, start: Double, duration: Double) {
        let x = (playback.currentTime - start) / duration * size.width
        guard x >= 0, x <= size.width else { return }
        var line = Path()
        line.move(to: CGPoint(x: x, y: 0))
        line.addLine(to: CGPoint(x: x, y: size.height))
        context.stroke(line, with: .color(.white.opacity(0.8)), lineWidth: 1)
    }

    private func visibleRange(_ data: AnalysisPresentation) -> (Double, Double) {
        if sampleWindowViewportState.canRenderCachedWindow,
           let requestedRange = sampleWindowViewportState.requestedRange,
           let sampleWindow {
            return (Double(requestedRange.startFrame) / sampleWindow.sampleRate, Double(requestedRange.frameCount) / sampleWindow.sampleRate)
        }
        return analysisVisibleRange(data)
    }

    private func analysisVisibleRange(_ data: AnalysisPresentation) -> (Double, Double) {
        let viewport = PlaybackTimeline.analysisViewport(
            playhead: playback.currentTime,
            analysisDuration: data.duration,
            zoom: zoom,
            sourceDuration: playback.duration
        )
        return (viewport.start, viewport.duration)
    }

    private func frequencyLabel(_ frequency: Double) -> String {
        frequency >= 1000 ? String(format: "%.1f k", frequency / 1000) : String(format: "%.0f Hz", frequency)
    }

    private func timeLabel(_ time: Double) -> String {
        String(format: "%02d:%05.2f", Int(time) / 60, time.truncatingRemainder(dividingBy: 60))
    }

    private func load(_ url: URL) {
        let analysisRequestID = analysisRequestGeneration.begin()
        sampleWindowRequestID = nil
        sampleWindow = nil
        workingSampleWindow = nil
        drawPatches.reset(for: url)
        selectedDrawChannel = 0
        drawStroke = nil
        sampleWindowViewportState.clear()
        hoveredSampleFrame = nil
        isLoading = true
        errorMessage = nil
        presentation = nil
        do {
            try playback.load(url)
        } catch {
            playback.reportLoadFailure(error)
        }
        Task {
            do {
                let result = try await Task.detached(priority: .userInitiated) {
                    try Self.prepareAnalysis(from: url)
                }.value
                guard analysisRequestGeneration.accepts(analysisRequestID) else { return }
                presentation = result
                loadSampleWindow(result)
            } catch {
                guard analysisRequestGeneration.accepts(analysisRequestID) else { return }
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    nonisolated private static func prepareAnalysis(from url: URL) throws -> AnalysisPresentation {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        guard format.commonFormat == .pcmFormatFloat32,
              let capacity = UInt32(exactly: min(file.length, Int64(format.sampleRate * 60))),
              capacity >= 512,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity),
              let channels = buffer.floatChannelData else {
            throw NSError(domain: "AudioForgeAnalysis", code: 1, userInfo: [NSLocalizedDescriptionKey: "This file has no readable 512-frame float audio segment."])
        }
        try file.read(into: buffer, frameCount: capacity)
        let frames = Int(buffer.frameLength)
        let channelCount = Int(format.channelCount)
        guard frames >= 512, channelCount > 0, channelCount <= 32,
              format.sampleRate >= 8000, format.sampleRate <= 384000 else {
            throw NSError(domain: "AudioForgeAnalysis", code: 2, userInfo: [NSLocalizedDescriptionKey: "The audio format is outside the analysis limits (8–384 kHz, 1–32 channels)."])
        }
        var interleaved = [Float](repeating: 0, count: frames * channelCount)
        for frame in 0..<frames {
            for channel in 0..<channelCount {
                interleaved[frame * channelCount + channel] = channels[channel][frame]
            }
        }
        let data = interleaved.withUnsafeBytes { Data($0) }
        let analysis = try AudioForgeBridge.analyzeSamples(
            data,
            frameCount: UInt64(frames),
            channelCount: UInt32(channelCount),
            sampleRate: UInt32(format.sampleRate),
            channelIndex: 0,
            fftSize: 512,
            hopSize: 1024,
            waveformBucketCount: 600
        )
        return AnalysisPresentation(
            title: url.deletingPathExtension().lastPathComponent,
            sourceURL: url,
            sourceFrameCount: analysis.sourceFrameCount,
            sampleRate: analysis.sampleRate,
            fftSize: analysis.fftSize,
            frameStarts: analysis.frameStarts.map { $0.doubleValue },
            frequenciesHz: analysis.frequenciesHz.map { $0.doubleValue },
            magnitudes: analysis.magnitudes.map { $0.floatValue },
            waveformPeaks: analysis.waveformPeaks.map { $0.floatValue },
            waveformTimesSeconds: analysis.waveformTimesSeconds.map { $0.doubleValue }
        )
    }

    private func loadSampleWindow(_ data: AnalysisPresentation) {
        guard playback.sourceFrameCount > 0,
              let timeline = PlaybackTimeline(frameCount: playback.sourceFrameCount, sampleRate: Double(data.sampleRate)) else { return }
        let (startSeconds, duration) = analysisVisibleRange(data)
        let startFrame = timeline.frame(at: startSeconds)
        let endFrame = timeline.frame(at: startSeconds + duration)
        guard endFrame > startFrame, endFrame - startFrame <= 8192 else {
            sampleWindow = nil
            workingSampleWindow = nil
            sampleWindowViewportState.clear()
            hoveredSampleFrame = nil
            sampleWindowRequestID = nil
            return
        }
        let requestedRange = PlaybackFrameRange(startFrame: startFrame, endFrame: endFrame)
        if sampleWindowViewportState.request(sourceURL: data.sourceURL, range: requestedRange) {
            sampleWindowRequestID = nil
            return
        }
        let requestID = UUID()
        sampleWindowRequestID = requestID
        Task {
            do {
                let loaded = try await Task.detached(priority: .userInitiated) {
                    try Self.readSampleWindow(from: data.sourceURL, startFrame: startFrame, frameCount: endFrame - startFrame)
                }.value
                guard sampleWindowRequestID == requestID else { return }
                sampleWindow = loaded
                let overlaidSamples = drawPatches.applying(
                    to: loaded.samples,
                    sourceURL: data.sourceURL,
                    startFrame: loaded.startFrame,
                    channelCount: loaded.channelCount
                ) ?? loaded.samples
                workingSampleWindow = SamplePCMWindow(
                    startFrame: loaded.startFrame,
                    sampleRate: loaded.sampleRate,
                    channelCount: loaded.channelCount,
                    samples: overlaidSamples
                )
                selectedDrawChannel = min(selectedDrawChannel, loaded.channelCount - 1)
                sampleWindowViewportState.installCache(
                    sourceURL: data.sourceURL,
                    range: PlaybackFrameRange(startFrame: loaded.startFrame, endFrame: loaded.endFrame)
                )
                sampleWindowRequestID = nil
            } catch {
                guard sampleWindowRequestID == requestID else { return }
                sampleWindow = nil
                workingSampleWindow = nil
                sampleWindowRequestID = nil
                errorMessage = "Sample view unavailable: \(error.localizedDescription)"
            }
        }
    }

    nonisolated private static func readSampleWindow(from url: URL, startFrame: UInt64, frameCount: UInt64) throws -> SamplePCMWindow {
        guard frameCount > 0, frameCount <= 8192,
              let framePosition = AVAudioFramePosition(exactly: startFrame),
              let capacity = AVAudioFrameCount(exactly: frameCount) else {
            throw NSError(domain: "AudioForgeSampleView", code: 1, userInfo: [NSLocalizedDescriptionKey: "The requested PCM window exceeds the supported bounds."])
        }
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        let file = try AVAudioFile(forReading: url)
        guard file.processingFormat.commonFormat == .pcmFormatFloat32,
              file.processingFormat.channelCount > 0,
              startFrame <= UInt64(file.length),
              frameCount <= UInt64(file.length) - startFrame,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: capacity) else {
            throw NSError(domain: "AudioForgeSampleView", code: 2, userInfo: [NSLocalizedDescriptionKey: "This source cannot provide the requested bounded float PCM window."])
        }
        file.framePosition = framePosition
        try file.read(into: buffer, frameCount: capacity)
        guard buffer.frameLength == capacity, let channels = buffer.floatChannelData else {
            throw NSError(domain: "AudioForgeSampleView", code: 3, userInfo: [NSLocalizedDescriptionKey: "The source returned an incomplete PCM window."])
        }
        let channelCount = Int(file.processingFormat.channelCount)
        guard channelCount > 0, channelCount <= 32 else {
            throw NSError(domain: "AudioForgeSampleView", code: 4, userInfo: [NSLocalizedDescriptionKey: "The source channel count exceeds the supported Draw limit."])
        }
        var samples = [Float](repeating: 0, count: Int(buffer.frameLength) * channelCount)
        for frame in 0..<Int(buffer.frameLength) {
            for channel in 0..<channelCount {
                samples[frame * channelCount + channel] = channels[channel][frame]
            }
        }
        return SamplePCMWindow(
            startFrame: startFrame,
            sampleRate: file.processingFormat.sampleRate,
            channelCount: channelCount,
            samples: samples
        )
    }
}
