import SwiftUI
import ServiceManagement
import Carbon

/// Settings view matching menubar-settings.png with first-class controls for Trackpad Height and Visual Overlay HUD.
public struct SettingsView: View {
    @Bindable var config = GestureConfiguration.shared
    var onBack: () -> Void
    var onQuit: () -> Void
    @State private var showQuitConfirmation: Bool = false

    public init(onBack: @escaping () -> Void, onQuit: @escaping () -> Void) {
        self.onBack = onBack
        self.onQuit = onQuit
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 8) {
                GlideTrackpadIcon(size: 24)
                Text("Settings")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 12)

            // Settings Content List
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // Section: Edge Gestures
                VStack(alignment: .leading, spacing: 8) {
                    Text("Edge Slide Gestures")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)

                    VStack(spacing: 10) {
                        EdgePickerRow(edgeTitle: "Left Edge", action: $config.leftEdgeAction)
                        EdgePickerRow(edgeTitle: "Right Edge", action: $config.rightEdgeAction)
                        EdgePickerRow(edgeTitle: "Top Edge", action: $config.topEdgeAction)
                        EdgePickerRow(edgeTitle: "Bottom Edge", action: $config.bottomEdgeAction)

                        // Active Trackpad Height Picker
                        SettingsRow(
                            icon: "rectangle.bottomhalf.filled",
                            title: "Trackpad Height",
                            subtitle: heightModeDescription,
                            infoTooltip: "Only applies to vertical edges (Left & Right) to prevent accidental palm triggers. Top and Bottom horizontal edges don't need adjustment."
                        ) {
                            Picker("", selection: $config.edgeZoneHeightMode) {
                                Text("Entire Edge").tag(0)
                                Text("Bottom Half").tag(1)
                                Text("Bottom Quarter").tag(2)
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .frame(width: 125)
                        }

                        // Require Fn or Option
                        SettingsRow(
                            icon: "option",
                            title: "Require Fn or ⌥",
                            subtitle: "Only slide while holding a modifier"
                        ) {
                            Toggle("", isOn: $config.requireModifier)
                                .labelsHidden()
                                .toggleStyle(SwitchToggleStyle(tint: Color.glideAccent))
                        }
                    }
                }

                Divider()

                // Section: Corner Double-Taps
                VStack(alignment: .leading, spacing: 8) {
                    Text("Corner Double-Taps")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)

                    VStack(spacing: 10) {
                        TapActionPickerRow(title: "Top-Left", action: $config.topLeftAction)
                        TapActionPickerRow(title: "Top-Right", action: $config.topRightAction)
                        TapActionPickerRow(title: "Bottom-Left", action: $config.bottomLeftAction)
                        TapActionPickerRow(title: "Bottom-Right", action: $config.bottomRightAction)
                    }
                }

                Divider()

                // Section: Three-Finger Tap
                VStack(alignment: .leading, spacing: 8) {
                    Text("Three-Finger Tap")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)

                    VStack(spacing: 10) {
                        TapActionPickerRow(title: "Tap Anywhere", subtitle: "Quick tap with 3 fingers", action: $config.threeFingerTapAction)
                    }
                }

                Divider()

                // Section: While Sliding
                VStack(alignment: .leading, spacing: 8) {
                    Text("While Sliding")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)

                    VStack(spacing: 10) {
                        // Freeze Cursor
                        SettingsRow(
                            icon: "location.north.fill",
                            title: "Freeze Cursor",
                            subtitle: "Pointer stays put while sliding"
                        ) {
                            Toggle("", isOn: $config.isCursorFreezeEnabled)
                                .labelsHidden()
                                .toggleStyle(SwitchToggleStyle(tint: Color.glideAccent))
                        }

                        // Fine Control
                        SettingsRow(
                            icon: "dial.low.fill",
                            title: "Fine Control",
                            subtitle: "Hold ⇧ ⌥ for quarter steps"
                        ) {
                            Toggle("", isOn: $config.isFineControlEnabled)
                                .labelsHidden()
                                .toggleStyle(SwitchToggleStyle(tint: Color.glideAccent))
                        }

                        // Visual Overlay HUD
                        SettingsRow(
                            icon: "macwindow.on.rectangle",
                            title: "Visual Overlay HUD",
                            subtitle: "Floating bezel indicator on screen"
                        ) {
                            Toggle("", isOn: $config.showOverlay)
                                .labelsHidden()
                                .toggleStyle(SwitchToggleStyle(tint: Color.glideAccent))
                        }

                        // Haptic Feedback
                        SettingsRow(
                            icon: "waveform",
                            title: "Haptic Feedback",
                            subtitle: "Step clicks, 50% detent & boundary bump"
                        ) {
                            Picker("", selection: $config.hapticStrength) {
                                Text("Strong").tag(2)
                                Text("Subtle").tag(1)
                                Text("Off").tag(0)
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .frame(width: 95)
                        }
                    }
                }

                Divider()

                // Section: General
                VStack(alignment: .leading, spacing: 8) {
                    Text("General")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)

                    VStack(spacing: 10) {
                        // Appearance
                        HStack(spacing: 10) {
                            Image(systemName: "circle.lefthalf.filled")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 28, height: 28)
                                .background(Color.glideAccent)
                                .clipShape(Circle())

                            Text("Appearance")
                                .font(.system(size: 13, weight: .medium))

                            Spacer()

                            Picker("", selection: Binding(
                                get: { config.appearanceMode == "dark" ? "dark" : "light" },
                                set: { config.appearanceMode = $0 }
                            )) {
                                Text("Light").tag("light")
                                Text("Dark").tag("dark")
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 110)
                        }

                        // Global Shortcut
                        SettingsRow(
                            icon: "keyboard",
                            title: "Global Shortcut",
                            subtitle: "Toggle Glide menu from anywhere"
                        ) {
                            HotkeyRecorderView(hotkey: $config.hotkey)
                        }

                        // Open at Login
                        SettingsRow(
                            icon: "power",
                            title: "Open at Login",
                            subtitle: ""
                        ) {
                            Toggle("", isOn: Binding(
                                get: { config.launchAtLogin },
                                set: { config.launchAtLogin = $0 }
                            ))
                            .labelsHidden()
                            .toggleStyle(SwitchToggleStyle(tint: Color.glideAccent))
                        }

                        // Automatically Check for Updates
                        SettingsRow(
                            icon: "arrow.triangle.2.circlepath",
                            title: "Auto-Check for Updates",
                            subtitle: "Notify when a new version is available"
                        ) {
                            Toggle("", isOn: $config.autoCheckUpdates)
                                .labelsHidden()
                                .toggleStyle(SwitchToggleStyle(tint: Color.glideAccent))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 6)
        }

            Spacer(minLength: 4)

            Divider()

            // Footer
            HStack {
                Button(action: onBack) {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Back")
                            .font(.system(size: 13, weight: .medium))

                        Text("⌘,")
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1.5)
                            .background(Color.primary.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 3.5, style: .continuous))
                    }
                    .foregroundColor(.primary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(",", modifiers: .command)

                Spacer()

                Text("Version \(UpdateChecker.shared.currentVersion)")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)

                Spacer()

                MenuOptionsButton()
                    .frame(width: 22, height: 22)

                Button(action: { showQuitConfirmation = true }) {
                    Image(systemName: "power")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Quit Glide (⌘Q)")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .alert("Quit Glide?", isPresented: $showQuitConfirmation) {
            Button("Quit Glide", role: .destructive) {
                onQuit()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Trackpad edge gestures will stop working until you relaunch Glide.")
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("GlideRequestQuitConfirmation"))) { _ in
            showQuitConfirmation = true
        }
    }

    private var heightModeDescription: String {
        switch config.edgeZoneHeightMode {
        case 0: return "Full edge (100%)"
        case 1: return "Lower 50% only"
        case 2: return "Lower 25% only"
        default: return "Full edge"
        }
    }
}

private struct SettingsRow<Trailing: View>: View {
    var icon: String
    var iconBg: Color = Color.glideAccent
    var iconColor: Color = .white
    var title: String
    var subtitle: String
    var infoTooltip: String? = nil
    @ViewBuilder var trailing: Trailing

    @State private var showInfo: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(iconColor)
                    .frame(width: 28, height: 28)
                    .background(iconBg)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Text(title)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.primary)

                        if let tooltip = infoTooltip {
                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    showInfo.toggle()
                                }
                            } label: {
                                Image(systemName: showInfo ? "info.circle.fill" : "info.circle")
                                    .font(.system(size: 12))
                                    .foregroundColor(showInfo ? Color.glideAccent : .secondary)
                            }
                            .buttonStyle(.plain)
                            .help(tooltip)
                        }
                    }

                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                trailing
                    .fixedSize()
            }

            if showInfo, let tooltip = infoTooltip {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 11))
                        .foregroundColor(Color.glideAccent)
                        .padding(.top, 1)

                    Text(tooltip)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.06)))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

private struct TapActionPickerRow: View {
    let title: String
    var subtitle: String? = nil
    @Binding var action: TapAction

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: action.iconName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 28, height: 28)
                .background(action == .none ? Color.secondary.opacity(0.35) : Color.glideAccent)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Picker("", selection: $action) {
                ForEach(TapAction.allCases) { opt in
                    Text(opt.displayName).tag(opt)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(width: 155)
        }
    }
}

private struct EdgePickerRow: View {
    let edgeTitle: String
    @Binding var action: EdgeAction

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: action.iconName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 28, height: 28)
                .background(action == .none ? Color.secondary.opacity(0.35) : Color.glideAccent)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(edgeTitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Picker("", selection: $action) {
                ForEach(EdgeAction.allCases) { opt in
                    Text(opt.displayName).tag(opt)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(width: 155)
        }
    }
}

private struct HotkeyRecorderView: View {
    @Binding var hotkey: HotkeyCombination?
    @State private var isRecording: Bool = false
    @State private var eventMonitor: Any?

    var body: some View {
        HStack(spacing: 6) {
            Button(action: {
                if isRecording {
                    stopRecording()
                } else {
                    startRecording()
                }
            }) {
                HStack(spacing: 5) {
                    if isRecording {
                        Text("Type Shortcut…")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white)
                    } else if let hk = hotkey {
                        Text(hk.displayString)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(.primary)
                    } else {
                        Text("Record Shortcut")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isRecording ? Color.glideAccent : Color.primary.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(isRecording ? Color.glideAccent : Color.primary.opacity(0.12), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .focusable(false)

            if hotkey != nil && !isRecording {
                Button(action: {
                    hotkey = nil
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .focusable(false)
                .help("Clear shortcut")
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    private func startRecording() {
        isRecording = true
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { event in
            if event.keyCode == UInt16(kVK_Escape) {
                stopRecording()
                return nil
            }

            let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
            guard !flags.isEmpty else {
                return nil
            }

            let carbonMods = HotkeyCombination.carbonModifiers(from: flags)
            hotkey = HotkeyCombination(keyCode: UInt32(event.keyCode), carbonModifiers: carbonMods)
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}
