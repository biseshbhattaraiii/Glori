import AppKit
import AVFoundation
import Combine
import CoreMedia
@preconcurrency import ScreenCaptureKit

enum RapidTakePhase: Equatable {
    case idle
    case preparing
    case recording
    case saving
    case failed(String)
}

@MainActor
final class RapidTakeRecorder: ObservableObject {
    @Published private(set) var phase: RapidTakePhase = .idle
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var takeNumber = 0
    @Published private(set) var sessionFolderURL: URL?
    @Published private(set) var lastSavedURL: URL?

    var onStateChange: (() -> Void)?

    private var engine: AnyObject?
    private var timer: Timer?
    private var recordingStartedAt: Date?

    var isRecording: Bool {
        phase == .recording
    }

    var elapsedText: String {
        let seconds = max(0, Int(elapsed))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    func toggle() {
        if #available(macOS 15.0, *) {
            let recorderEngine: RapidTakeEngine
            if let existing = engine as? RapidTakeEngine {
                recorderEngine = existing
            } else {
                recorderEngine = RapidTakeEngine(owner: self)
                engine = recorderEngine
            }

            Task { @MainActor in
                await recorderEngine.toggle()
            }
        } else {
            openLegacyRecorder()
        }
    }

    func openSessionFolder() {
        if let lastSavedURL {
            NSWorkspace.shared.activateFileViewerSelecting([lastSavedURL])
        } else if let sessionFolderURL {
            NSWorkspace.shared.open(sessionFolderURL)
        } else {
            let movies = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask)[0]
            NSWorkspace.shared.open(movies)
        }
    }

    func openScreenRecordingSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") else { return }
        NSWorkspace.shared.open(url)
    }

    fileprivate func setPreparing(take: Int, folder: URL) {
        takeNumber = take
        sessionFolderURL = folder
        transition(to: .preparing)
    }

    fileprivate func setRecording() {
        recordingStartedAt = Date()
        elapsed = 0
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let recordingStartedAt = self.recordingStartedAt else { return }
                self.elapsed = Date().timeIntervalSince(recordingStartedAt)
            }
        }
        transition(to: .recording)
        NSSound(named: "Tink")?.play()
    }

    fileprivate func setSaving() {
        stopTimer()
        transition(to: .saving)
    }

    fileprivate func setFinished(url: URL) {
        stopTimer()
        lastSavedURL = url
        transition(to: .idle)
        NSSound(named: "Glass")?.play()
    }

    fileprivate func setFailed(_ message: String) {
        stopTimer()
        transition(to: .failed(message))
    }

    private func transition(to newPhase: RapidTakePhase) {
        phase = newPhase
        onStateChange?()
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        recordingStartedAt = nil
    }

    private func openLegacyRecorder() {
        let screenshotURL = URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: screenshotURL, configuration: configuration) { _, error in
            if error != nil { NSSound.beep() }
        }
    }
}

@available(macOS 15.0, *)
@MainActor
private final class RapidTakeEngine: NSObject, SCRecordingOutputDelegate, SCStreamDelegate {
    private weak var owner: RapidTakeRecorder?
    private var stream: SCStream?
    private var recordingOutput: SCRecordingOutput?
    private var currentOutputURL: URL?
    private var sessionFolderURL: URL?
    private var takeNumber = 0

    init(owner: RapidTakeRecorder) {
        self.owner = owner
    }

    func toggle() async {
        guard let owner else { return }
        switch owner.phase {
        case .idle, .failed:
            await start()
        case .recording:
            await stop()
        case .preparing, .saving:
            break
        }
    }

    private func start() async {
        do {
            let folder = try sessionFolder()
            let nextTake = takeNumber + 1
            let outputURL = makeOutputURL(folder: folder, take: nextTake)
            owner?.setPreparing(take: nextTake, folder: folder)

            let content = try await SCShareableContent.current
            guard let display = selectedDisplay(from: content.displays) else {
                throw RapidTakeError.noDisplay
            }

            let filter = SCContentFilter(display: display, excludingApplications: [], exceptingWindows: [])
            filter.includeMenuBar = false

            let configuration = SCStreamConfiguration()
            configuration.width = display.width
            configuration.height = display.height
            configuration.minimumFrameInterval = CMTime(value: 1, timescale: 30)
            configuration.queueDepth = 6
            configuration.showsCursor = true
            configuration.showMouseClicks = true
            configuration.capturesAudio = true
            configuration.excludesCurrentProcessAudio = true
            configuration.sampleRate = 48_000
            configuration.channelCount = 2
            configuration.captureMicrophone = true
            configuration.streamName = "Glori Rapid Take \(nextTake)"

            let outputConfiguration = SCRecordingOutputConfiguration()
            outputConfiguration.outputURL = outputURL
            outputConfiguration.outputFileType = .mp4
            outputConfiguration.videoCodecType = .h264

            let output = SCRecordingOutput(configuration: outputConfiguration, delegate: self)
            let captureStream = SCStream(filter: filter, configuration: configuration, delegate: self)
            try captureStream.addRecordingOutput(output)

            stream = captureStream
            recordingOutput = output
            currentOutputURL = outputURL
            takeNumber = nextTake
            try await captureStream.startCapture()
        } catch {
            cleanup()
            owner?.setFailed(errorMessage(for: error))
        }
    }

    private func stop() async {
        guard let stream else { return }
        owner?.setSaving()
        do {
            try await stream.stopCapture()
        } catch {
            cleanup()
            owner?.setFailed("Glori couldn't finish this take: \(error.localizedDescription)")
        }
    }

    nonisolated func recordingOutputDidStartRecording(_ recordingOutput: SCRecordingOutput) {
        Task { @MainActor [weak self] in
            self?.owner?.setRecording()
        }
    }

    nonisolated func recordingOutputDidFinishRecording(_ recordingOutput: SCRecordingOutput) {
        Task { @MainActor [weak self] in
            guard let self, let url = self.currentOutputURL else { return }
            self.cleanup()
            self.owner?.setFinished(url: url)
        }
    }

    nonisolated func recordingOutput(_ recordingOutput: SCRecordingOutput, didFailWithError error: any Error) {
        let message = error.localizedDescription
        Task { @MainActor [weak self] in
            self?.cleanup()
            self?.owner?.setFailed("Rapid Take failed: \(message)")
        }
    }

    nonisolated func stream(_ stream: SCStream, didStopWithError error: any Error) {
        let message = error.localizedDescription
        Task { @MainActor [weak self] in
            guard let self, self.owner?.phase != .saving else { return }
            self.cleanup()
            self.owner?.setFailed("Screen recording stopped: \(message)")
        }
    }

    private func cleanup() {
        stream = nil
        recordingOutput = nil
        currentOutputURL = nil
    }

    private func sessionFolder() throws -> URL {
        if let sessionFolderURL { return sessionFolderURL }

        let movies = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask)[0]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let folder = movies
            .appendingPathComponent("Glori", isDirectory: true)
            .appendingPathComponent("Rapid Takes", isDirectory: true)
            .appendingPathComponent("Session \(formatter.string(from: Date()))", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        sessionFolderURL = folder
        return folder
    }

    private func makeOutputURL(folder: URL, take: Int) -> URL {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH.mm.ss"
        return folder.appendingPathComponent(
            String(format: "Take %02d — %@.mp4", take, formatter.string(from: Date()))
        )
    }

    private func selectedDisplay(from displays: [SCDisplay]) -> SCDisplay? {
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? NSScreen.main
        let screenNumber = screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        let displayID = screenNumber?.uint32Value
        return displays.first(where: { $0.displayID == displayID }) ?? displays.first
    }

    private func errorMessage(for error: any Error) -> String {
        let description = error.localizedDescription
        if description.localizedCaseInsensitiveContains("permission") ||
            description.localizedCaseInsensitiveContains("denied") {
            return "Allow Glori in System Settings → Privacy & Security → Screen & System Audio Recording, then try again."
        }
        return "Glori couldn't start this take: \(description)"
    }
}

private enum RapidTakeError: LocalizedError {
    case noDisplay

    var errorDescription: String? {
        "Glori couldn't find a display to record."
    }
}
