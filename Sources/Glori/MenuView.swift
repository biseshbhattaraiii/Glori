import SwiftUI

struct MenuView: View {
    @ObservedObject var state: AppState
    @ObservedObject var recorder: RapidTakeRecorder
    let openSettings: () -> Void
    let chooseWallpaper: () -> Void
    let toggleRecording: () -> Void
    let quit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            modePicker

            Text(state.mode.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .italic()

            if state.mode != .standard {
                controls
            }

            rapidTakeCard

            Divider()

            HStack {
                Label("Hold Option to reveal", systemImage: "eye")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Quit", action: quit)
                    .buttonStyle(.plain)
                    .keyboardShortcut("q")
            }

            HStack(spacing: 6) {
                Image(systemName: "lock.shield")
                Text("Free and open source · Local only · No account")
            }
            .font(.caption2)
            .foregroundStyle(.tertiary)
        }
        .padding(16)
        .frame(width: 380)
    }

    private var rapidTakeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: toggleRecording) {
                HStack(spacing: 10) {
                    Image(systemName: recorder.isRecording ? "stop.circle.fill" : "record.circle.fill")
                        .font(.title3)
                        .foregroundStyle(recorder.isRecording ? .red : .indigo)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(rapidTakeTitle)
                            .font(.subheadline.weight(.semibold))
                        Text(rapidTakeSubtitle)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(state.shortcut(for: .recordScreen).displayString)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                .padding(10)
                .background(recorder.isRecording ? Color.red.opacity(0.11) : Color.indigo.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .disabled(recorder.phase == .preparing || recorder.phase == .saving)

            if case .failed(let message) = recorder.phase {
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(message)
                        .font(.caption2)
                    Spacer()
                    Button("Permissions", action: recorder.openScreenRecordingSettings)
                        .font(.caption2)
                }
            } else if recorder.sessionFolderURL != nil {
                HStack {
                    Label("Session: \(recorder.takeNumber) take\(recorder.takeNumber == 1 ? "" : "s")", systemImage: "film.stack")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Show Takes", action: recorder.openSessionFolder)
                        .font(.caption2)
                        .buttonStyle(.plain)
                }
            }
        }
    }

    private var rapidTakeTitle: String {
        switch recorder.phase {
        case .idle: "Start Rapid Take"
        case .preparing: "Preparing Take \(recorder.takeNumber)…"
        case .recording: "Stop & save Take \(recorder.takeNumber)"
        case .saving: "Saving Take \(recorder.takeNumber)…"
        case .failed: "Try Rapid Take again"
        }
    }

    private var rapidTakeSubtitle: String {
        switch recorder.phase {
        case .idle: "One shortcut. Every stop saves a clean new clip."
        case .preparing: "Capturing the display under your pointer"
        case .recording: "● \(recorder.elapsedText)  ·  Voice + system audio"
        case .saving: "Finishing the MP4—your next take is almost ready"
        case .failed: "Check permission below, then retry"
        }
    }

    private var header: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "rectangle.inset.filled.and.person.filled")
                    .foregroundStyle(.indigo)
                Text("Glori")
                    .font(.headline)
            }
            Spacer()
            Button(action: openSettings) {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.plain)
            .help("Settings")
        }
    }

    private var modePicker: some View {
        HStack(spacing: 8) {
            ForEach(VeilMode.allCases) { mode in
                Button {
                    state.mode = mode
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: mode.symbol)
                            .font(.title3)
                        Text(mode.title)
                            .font(.subheadline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                    .padding(10)
                    .background(modeBackground(mode))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(mode == state.mode ? Color.indigo : Color.secondary.opacity(0.18), lineWidth: 1.5)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Surface")
                    .font(.subheadline.weight(.medium))
                Picker("Surface", selection: surfaceBinding) {
                    ForEach(VeilSurface.allCases) { surface in
                        Text(surface.title).tag(surface)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
            }

            if state.activeSurface == .dim {
                HStack {
                    Text("Intensity")
                        .font(.subheadline.weight(.medium))
                    Picker("Intensity", selection: strengthBinding) {
                        ForEach(DimStrength.allCases) { strength in
                            Text(strength.title).tag(strength)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                }
            }

            if state.activeSurface == .wallpaper {
                HStack(spacing: 10) {
                    wallpaperPreview
                    Button(action: chooseWallpaper) {
                        VStack(spacing: 5) {
                            Image(systemName: "photo.badge.plus")
                            Text("Choose")
                                .font(.caption2)
                        }
                        .frame(width: 64, height: 54)
                    }
                    .buttonStyle(.bordered)
                    Toggle("Animate", isOn: $state.liveGradient)
                        .toggleStyle(.switch)
                        .disabled(state.wallpaperImage != nil)
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private var wallpaperPreview: some View {
        if let image = state.wallpaperImage {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(maxWidth: .infinity, minHeight: 58, maxHeight: 58)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(alignment: .bottomTrailing) {
                    Button {
                        state.setWallpaper(url: nil)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }
                    .buttonStyle(.plain)
                    .padding(6)
                }
        } else {
            RoundedRectangle(cornerRadius: 10)
                .fill(
                    LinearGradient(
                        colors: [.indigo, .purple, .cyan.opacity(0.75)],
                        startPoint: .bottomLeading,
                        endPoint: .topTrailing
                    )
                )
                .frame(maxWidth: .infinity, minHeight: 58, maxHeight: 58)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "checkmark.circle.fill")
                        .padding(6)
                        .foregroundStyle(.white)
                }
        }
    }

    private func modeBackground(_ mode: VeilMode) -> Color {
        mode == state.mode ? Color.indigo.opacity(0.14) : Color.secondary.opacity(0.06)
    }

    private var surfaceBinding: Binding<VeilSurface> {
        Binding(
            get: { state.activeSurface },
            set: { value in
                if state.mode == .ambience {
                    state.ambienceSurface = value
                } else {
                    state.focusSurface = value
                }
            }
        )
    }

    private var strengthBinding: Binding<DimStrength> {
        Binding(
            get: { state.activeStrength },
            set: { value in
                if state.mode == .ambience {
                    state.ambienceStrength = value
                } else {
                    state.focusStrength = value
                }
            }
        )
    }
}

struct SettingsView: View {
    @ObservedObject var state: AppState

    var body: some View {
        Form {
            Section("General") {
                Toggle("Launch at login", isOn: $state.launchAtLogin)
                Toggle("Shake mouse to toggle the veil", isOn: $state.shakeMouse)
                Toggle("Apply to all displays", isOn: $state.applyAllDisplays)
            }

            Section("Shortcuts") {
                Toggle("Enable keyboard shortcuts", isOn: $state.keyboardShortcuts)
                ForEach(ShortcutAction.allCases) { action in
                    LabeledContent(action.title) {
                        ShortcutRecorderView(
                            shortcut: state.shortcut(for: action),
                            onChange: { state.setShortcut($0, for: action) }
                        )
                        .frame(width: 130, height: 26)
                        .disabled(!state.keyboardShortcuts)
                    }
                }
                if let issue = state.shortcutRegistrationIssue {
                    Label(issue, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                HStack {
                    Text("Click a shortcut, then type a new combination.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Restore Defaults", action: state.resetShortcuts)
                }
                LabeledContent("Temporary reveal", value: "Hold ⌥")
            }

            Section("Privacy") {
                Label("Glori works entirely on this Mac.", systemImage: "checkmark.shield")
                Text("No account, analytics, cloud service, or network calls.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding(8)
        .frame(width: 520, height: 570)
    }
}
