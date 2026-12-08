import SwiftUI
import AppKit

public struct GlideTrackpadIcon: View {
    public var size: CGFloat = 22

    public init(size: CGFloat = 22) {
        self.size = size
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(Color.primary.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                        .stroke(Color.primary.opacity(0.18), lineWidth: 1)
                )

            HStack {
                // Left edge bar (Brightness - orange)
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color(red: 0.98, green: 0.55, blue: 0.12))
                    .frame(width: size * 0.14, height: size * 0.55)
                    .padding(.leading, size * 0.12)

                Spacer()

                // Right edge bar (Volume - blue)
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color(red: 0.22, green: 0.55, blue: 0.98))
                    .frame(width: size * 0.14, height: size * 0.55)
                    .padding(.trailing, size * 0.12)
            }

            // Central glide motion wave
            Path { path in
                let startX = size * 0.32
                let endX = size * 0.68
                let midY = size * 0.5
                path.move(to: CGPoint(x: startX, y: midY - size * 0.08))
                path.addCurve(
                    to: CGPoint(x: size * 0.5, y: midY + size * 0.06),
                    control1: CGPoint(x: startX + size * 0.08, y: midY - size * 0.12),
                    control2: CGPoint(x: size * 0.5 - size * 0.06, y: midY + size * 0.12)
                )
                path.addCurve(
                    to: CGPoint(x: endX, y: midY - size * 0.08),
                    control1: CGPoint(x: size * 0.5 + size * 0.06, y: midY),
                    control2: CGPoint(x: endX - size * 0.08, y: midY - size * 0.12)
                )
            }
            .stroke(Color.glideAccent, style: StrokeStyle(lineWidth: max(1.2, size * 0.07), lineCap: .round))
        }
        .frame(width: size, height: size)
    }
}

/// Main menu-bar dropdown view matching menubar-main.png.
public struct MenuBarPopupView: View {
    @Bindable var config = GestureConfiguration.shared

    @State private var brightnessVal: Float = BrightnessController.shared.currentBrightness()
    @State private var volumeVal: Float = VolumeController.shared.currentVolume()
    @State private var keyboardVal: Float = KeyboardBrightnessController.shared.currentBrightness()
    @State private var nightShiftVal: Float = NightShiftController.shared.currentWarmth()
    @State private var isMuted: Bool = VolumeController.shared.isMuted()
    @State private var showSettings: Bool = false
    @State private var showQuitConfirmation: Bool = false

    private let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    public init() {}

    public var body: some View {
        Group {
            if showSettings {
                SettingsView(
                    onBack: { showSettings = false },
                    onQuit: { NSApp.terminate(nil) }
                )
            } else {
                mainContent
            }
        }
        .preferredColorScheme(config.colorScheme)
        .onReceive(timer) { _ in
            brightnessVal = BrightnessController.shared.currentBrightness()
            volumeVal = VolumeController.shared.currentVolume()
            keyboardVal = KeyboardBrightnessController.shared.currentBrightness()
            nightShiftVal = NightShiftController.shared.currentWarmth()
            isMuted = VolumeController.shared.isMuted()
        }
        .onAppear {
            brightnessVal = BrightnessController.shared.currentBrightness()
            volumeVal = VolumeController.shared.currentVolume()
            keyboardVal = KeyboardBrightnessController.shared.currentBrightness()
            nightShiftVal = NightShiftController.shared.currentWarmth()
            isMuted = VolumeController.shared.isMuted()
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("GlideResetToMain"))) { _ in
            showSettings = false
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("GlideToggleSettings"))) { _ in
            showSettings.toggle()
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("GlideShowSettings"))) { _ in
            showSettings = true
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("GlideRequestQuitConfirmation"))) { _ in
            if !showSettings {
                showQuitConfirmation = true
            }
        }
        .frame(width: 320, height: 580)
        .background(Color.glideBackground.ignoresSafeArea())
    }

    private var hasBrightnessEdge: Bool {
        config.leftEdgeAction == .brightness ||
        config.rightEdgeAction == .brightness ||
        config.topEdgeAction == .brightness ||
        config.bottomEdgeAction == .brightness
    }

    private var hasVolumeEdge: Bool {
        config.leftEdgeAction == .volume ||
        config.rightEdgeAction == .volume ||
        config.topEdgeAction == .volume ||
        config.bottomEdgeAction == .volume
    }

    private var hasKeyboardEdge: Bool {
        (config.leftEdgeAction == .keyboardBacklight ||
         config.rightEdgeAction == .keyboardBacklight ||
         config.topEdgeAction == .keyboardBacklight ||
         config.bottomEdgeAction == .keyboardBacklight) &&
        KeyboardBrightnessController.shared.isSupported
    }

    private var hasNightShiftEdge: Bool {
        (config.leftEdgeAction == .nightShift ||
         config.rightEdgeAction == .nightShift ||
         config.topEdgeAction == .nightShift ||
         config.bottomEdgeAction == .nightShift) &&
        NightShiftController.shared.isSupported
    }

    private var hasAnySliderEdge: Bool {
        hasBrightnessEdge || hasVolumeEdge || hasKeyboardEdge || hasNightShiftEdge
    }

    private func edgeLabel(for action: EdgeAction) -> (text: String, icon: String?) {
        var edges: [(name: String, icon: String)] = []
        if config.leftEdgeAction == action { edges.append(("Left", "arrow.left")) }
        if config.rightEdgeAction == action { edges.append(("Right", "arrow.right")) }
        if config.topEdgeAction == action { edges.append(("Top", "arrow.up")) }
        if config.bottomEdgeAction == action { edges.append(("Bottom", "arrow.down")) }

        if edges.count == 1 {
            return ("\(edges[0].name) Edge", edges[0].icon)
        } else if edges.count > 1 {
            let names = edges.map { $0.name }.joined(separator: ", ")
            return ("\(names) Edges", nil)
        }
        return ("", nil)
    }

    @ViewBuilder
    private func edgeBadge(for action: EdgeAction, accentColor: Color) -> some View {
        let info = edgeLabel(for: action)
        if !info.text.isEmpty {
            HStack(spacing: 3) {
                if let icon = info.icon {
                    Image(systemName: icon)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(accentColor.opacity(0.85))
                }
                Text(info.text)
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 5)
            .padding(.vertical, 1.5)
            .background(Color.primary.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        }
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 8) {
                GlideTrackpadIcon(size: 24)
                Text("Glide")
                    .font(.system(size: 16, weight: .bold))

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 12)

            // Scrollable Content
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    // Top Status Card (Horizontal Sliders - dynamically displayed based on configured edges)
                    if hasAnySliderEdge {
                        VStack(spacing: 12) {
                            if hasBrightnessEdge {
                                ControlSliderRow(
                                    icon: "sun.max.fill",
                                    title: "BRIGHTNESS",
                                    accentColor: Color(red: 0.95, green: 0.58, blue: 0.15),
                                    value: Binding(
                                        get: { Double(brightnessVal) },
                                        set: { brightnessVal = BrightnessController.shared.setBrightness(Float($0)) }
                                    ),
                                    readout: "\(Int(round(brightnessVal * 100)))%"
                                ) {
                                    edgeBadge(for: .brightness, accentColor: Color(red: 0.95, green: 0.58, blue: 0.15))
                                }
                            }

                            if hasVolumeEdge {
                                ControlSliderRow(
                                    icon: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill",
                                    title: isMuted ? "MUTED" : "VOLUME",
                                    accentColor: Color(red: 0.2, green: 0.55, blue: 0.95),
                                    value: Binding(
                                        get: { Double(volumeVal) },
                                        set: {
                                            volumeVal = VolumeController.shared.setVolume(Float($0))
                                            isMuted = VolumeController.shared.isMuted()
                                        }
                                    ),
                                    readout: "\(Int(round(volumeVal * 100)))%"
                                ) {
                                    edgeBadge(for: .volume, accentColor: Color(red: 0.2, green: 0.55, blue: 0.95))
                                }
                            }

                            if hasKeyboardEdge {
                                ControlSliderRow(
                                    icon: "keyboard.fill",
                                    title: "KEYBOARD",
                                    accentColor: Color(red: 0.15, green: 0.75, blue: 0.85),
                                    value: Binding(
                                        get: { Double(keyboardVal) },
                                        set: { keyboardVal = KeyboardBrightnessController.shared.setBrightness(Float($0)) }
                                    ),
                                    readout: "\(Int(round(keyboardVal * 100)))%"
                                ) {
                                    edgeBadge(for: .keyboardBacklight, accentColor: Color(red: 0.15, green: 0.75, blue: 0.85))
                                }
                            }

                            if hasNightShiftEdge {
                                ControlSliderRow(
                                    icon: "sun.horizon.fill",
                                    title: "WARMTH",
                                    accentColor: Color(red: 1.0, green: 0.58, blue: 0.16),
                                    value: Binding(
                                        get: { Double(nightShiftVal) },
                                        set: { nightShiftVal = NightShiftController.shared.setWarmth(Float($0)) }
                                    ),
                                    readout: "\(Int(round(nightShiftVal * 100)))%"
                                ) {
                                    edgeBadge(for: .nightShift, accentColor: Color(red: 1.0, green: 0.58, blue: 0.16))
                                }
                            }
                        }
                        .glideCard()
                    }

                    // Calibration Card (Sensitivity & Edge Width)
                    VStack(spacing: 12) {
                        ControlSliderRow(
                            icon: "gauge.with.needle",
                            title: "SENSITIVITY",
                            accentColor: Color(red: 0.62, green: 0.38, blue: 0.95),
                            value: Binding(
                                get: { config.brightnessSensitivity },
                                set: {
                                    let stepped = round($0 * 10) / 10
                                    config.brightnessSensitivity = stepped
                                    config.volumeSensitivity = stepped
                                    config.keyboardSensitivity = stepped
                                    config.nightShiftSensitivity = stepped
                                }
                            ),
                            range: 0.4...2.6,
                            readout: String(format: "%.1f×", config.brightnessSensitivity)
                        )

                        ControlSliderRow(
                            icon: "arrow.left.and.right",
                            title: "EDGE WIDTH",
                            accentColor: Color(red: 0.18, green: 0.76, blue: 0.60),
                            value: Binding(
                                get: { config.edgeZoneWidth },
                                set: { config.edgeZoneWidth = round($0 * 100) / 100 }
                            ),
                            range: 0.04...0.15,
                            readout: "\(Int(round(config.edgeZoneWidth * 100)))%"
                        )
                    }
                    .glideCard()

                    // General Card
                    VStack(spacing: 12) {
                        // Appearance Row
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "circle.lefthalf.filled")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color(red: 0.22, green: 0.55, blue: 0.98))
                                Text("APPEARANCE")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            AppearanceSwitcher(mode: $config.appearanceMode)
                        }

                        // Global Shortcut Row
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "keyboard")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color(red: 0.95, green: 0.40, blue: 0.60))
                                Text("SHORTCUT")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            HotkeyRecorderView(hotkey: $config.hotkey)
                        }

                        // Open at Login Row
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "power")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color(red: 0.30, green: 0.78, blue: 0.48))
                                Text("OPEN AT LOGIN")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { config.launchAtLogin },
                                set: { config.launchAtLogin = $0 }
                            ))
                            .labelsHidden()
                            .toggleStyle(SwitchToggleStyle(tint: Color.glideAccent))
                        }

                        // Auto Updates Row
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color(red: 0.98, green: 0.65, blue: 0.15))
                                Text("AUTO-UPDATES")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: $config.autoCheckUpdates)
                                .labelsHidden()
                                .toggleStyle(SwitchToggleStyle(tint: Color.glideAccent))
                        }
                    }
                    .glideCard()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 6)
            }

            Spacer(minLength: 4)

            Divider()
                .padding(.top, 4)

            // Footer
            HStack {
                Button(action: { showSettings = true }) {
                    HStack(spacing: 5) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 13))
                        Text("Preferences")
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
                .focusable(false)
                .keyboardShortcut(",", modifiers: .command)

                Spacer()

                MenuOptionsButton()
                    .frame(width: 22, height: 22)

                Button(action: { showQuitConfirmation = true }) {
                    Image(systemName: "power")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .focusable(false)
                .help("Quit Glide (⌘Q)")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .alert("Quit Glide?", isPresented: $showQuitConfirmation) {
            Button("Quit Glide", role: .destructive) {
                NSApp.terminate(nil)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Trackpad edge gestures will stop working until you relaunch Glide.")
        }
    }
}

/// Interactive horizontal slider with customizable range and accent color.
struct HorizontalControlSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double> = 0.0...1.0
    let accentColor: Color

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let clampedVal = max(range.lowerBound, min(range.upperBound, value))
            let normalized = (range.upperBound > range.lowerBound) ? (clampedVal - range.lowerBound) / (range.upperBound - range.lowerBound) : 0.0
            let thumbX = CGFloat(normalized) * (width - 16) + 8

            ZStack(alignment: .leading) {
                // Background track
                Capsule()
                    .fill(Color.primary.opacity(0.08))
                    .frame(height: 16)

                // Active filled track
                Capsule()
                    .fill(accentColor)
                    .frame(width: max(16, thumbX + 8), height: 16)

                // White circular thumb knob
                Circle()
                    .fill(Color.white)
                    .frame(width: 14, height: 14)
                    .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)
                    .position(x: thumbX, y: 8)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let clampedX = max(0, min(width, gesture.location.x))
                        let percent = Double(clampedX / width)
                        let rawVal = range.lowerBound + percent * (range.upperBound - range.lowerBound)
                        value = max(range.lowerBound, min(range.upperBound, rawVal))
                    }
            )
        }
        .frame(height: 16)
    }
}

/// Reusable labeled control slider row with category icon, title, optional edge badge, and value readout.
struct ControlSliderRow<Badge: View>: View {
    let icon: String
    let title: String
    let accentColor: Color
    @Binding var value: Double
    var range: ClosedRange<Double> = 0.0...1.0
    let readout: String
    @ViewBuilder var badge: () -> Badge

    init(
        icon: String,
        title: String,
        accentColor: Color,
        value: Binding<Double>,
        range: ClosedRange<Double> = 0.0...1.0,
        readout: String,
        @ViewBuilder badge: @escaping () -> Badge = { EmptyView() }
    ) {
        self.icon = icon
        self.title = title
        self.accentColor = accentColor
        self._value = value
        self.range = range
        self.readout = readout
        self.badge = badge
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(accentColor)
                    Text(title)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.secondary)
                    badge()
                }
                Spacer()
                Text(readout)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(.primary)
            }

            HorizontalControlSlider(
                value: $value,
                range: range,
                accentColor: accentColor
            )
        }
    }
}

/// Consistent card container styling across Glide's popover cards.
struct GlideCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var paddingHorizontal: CGFloat = 14
    var paddingVertical: CGFloat = 12

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, paddingHorizontal)
            .padding(.vertical, paddingVertical)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.glideCardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(Color.glideCardBorder, lineWidth: 1)
                    )
            )
    }
}

extension View {
    func glideCard(cornerRadius: CGFloat = 16, horizontalPadding: CGFloat = 14, verticalPadding: CGFloat = 12) -> some View {
        modifier(GlideCardModifier(cornerRadius: cornerRadius, paddingHorizontal: horizontalPadding, paddingVertical: verticalPadding))
    }
}

/// Compact 3-way pill switcher for System (Auto), Light, and Dark appearance modes.
struct AppearanceSwitcher: View {
    @Binding var mode: String

    private let options: [(id: String, label: String, help: String)] = [
        ("system", "Auto", "Follow macOS System Appearance"),
        ("light", "Light", "Always Light Mode"),
        ("dark", "Dark", "Always Dark Mode")
    ]

    private var normalizedMode: String {
        (mode == "light" || mode == "dark") ? mode : "system"
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.id) { opt in
                let isSelected = normalizedMode == opt.id
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        mode = opt.id
                    }
                } label: {
                    Text(opt.label)
                        .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundColor(isSelected ? .white : .secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                                .fill(isSelected ? Color.glideAccent : Color.clear)
                        )
                }
                .buttonStyle(.plain)
                .focusable(false)
                .help(opt.help)
            }
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                .fill(Color.primary.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
        )
    }
}



