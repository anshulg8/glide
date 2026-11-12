import SwiftUI
import AppKit

/// Generates high-resolution 2x Retina screenshots of Glide's UI for README, documentation, and product showcases.
@MainActor
public enum ScreenshotGenerator {

    public static func generateAll() {
        print("==> Starting Glide Screenshot Generation...")

        let fileManager = FileManager.default
        let outputDir = URL(fileURLWithPath: "Resources/screenshots")
        try? fileManager.createDirectory(at: outputDir, withIntermediateDirectories: true)

        // 1. Render Main Menu Bar Popup (Dark & Light)
        print(" -> Rendering menubar_main.png (Dark & Light)...")
        let mainDark = PopoverContainerView(isDark: true) {
            ShowcaseMainPopup(isDark: true)
        }
        render(view: mainDark, size: CGSize(width: 360, height: 630), to: outputDir.appendingPathComponent("menubar_main.png"))

        let mainLight = PopoverContainerView(isDark: false) {
            ShowcaseMainPopup(isDark: false)
        }
        render(view: mainLight, size: CGSize(width: 360, height: 630), to: outputDir.appendingPathComponent("menubar_main_light.png"))

        // 2. Render Settings View (Dark & Light)
        print(" -> Rendering menubar_settings.png (Dark & Light)...")
        let settingsDark = PopoverContainerView(isDark: true) {
            ShowcaseSettingsView(isDark: true)
        }
        render(view: settingsDark, size: CGSize(width: 360, height: 630), to: outputDir.appendingPathComponent("menubar_settings.png"))

        let settingsLight = PopoverContainerView(isDark: false) {
            ShowcaseSettingsView(isDark: false)
        }
        render(view: settingsLight, size: CGSize(width: 360, height: 630), to: outputDir.appendingPathComponent("menubar_settings_light.png"))

        // 3. Render Floating Bezel HUDs
        print(" -> Rendering HUD overlays...")
        renderHUD(type: .brightness, value: 0.75, filename: "hud_brightness.png", in: outputDir)
        renderHUD(type: .volume, value: 0.60, filename: "hud_volume.png", in: outputDir)
        renderHUD(type: .keyboardBacklight, value: 0.85, filename: "hud_keyboard.png", in: outputDir)
        renderHUD(type: .nightShift, value: 0.50, filename: "hud_nightshift.png", in: outputDir)
        renderHUD(type: .microphone(isMuted: true), value: 0.0, filename: "hud_mic.png", in: outputDir)

        // 4. Render Hero Marketing Banner (1600x900)
        print(" -> Rendering hero_showcase.png...")
        let hero = HeroShowcaseView()
        render(view: hero, size: CGSize(width: 1600, height: 900), to: outputDir.appendingPathComponent("hero_showcase.png"))

        print("==> All screenshots generated successfully in Resources/screenshots/")
    }

    private static func renderHUD(type: GestureIndicatorType, value: Float, filename: String, in dir: URL) {
        let model = GestureOverlayModel()
        model.type = type
        model.value = value
        if case .microphone(let isMuted) = type {
            model.isMuted = isMuted
        }

        let hudView = ZStack {
            GestureOverlayView(model: model)
        }
        .padding(20)
        .preferredColorScheme(.dark)

        render(view: hudView, size: CGSize(width: 260, height: 98), to: dir.appendingPathComponent(filename))
    }

    private static func render<V: View>(view: V, size: CGSize, scale: CGFloat = 2.0, to fileURL: URL) {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = scale
        renderer.isOpaque = false

        if let cgImage = renderer.cgImage {
            let bitmapRep = NSBitmapImageRep(cgImage: cgImage)
            if let pngData = bitmapRep.representation(using: .png, properties: [:]) {
                try? pngData.write(to: fileURL)
            }
        }
    }
}

// MARK: - Popover Frame Wrapper with Realistic macOS Drop Shadow

struct PopoverContainerView<Content: View>: View {
    var isDark: Bool = true
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            content
                .frame(width: 320, height: 580)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(isDark ? Color(red: 0.12, green: 0.12, blue: 0.15) : Color(red: 0.98, green: 0.98, blue: 0.99))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.10), lineWidth: 1)
                        )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(isDark ? 0.50 : 0.20), radius: 20, x: 0, y: 12)
        }
        .padding(20)
        .preferredColorScheme(isDark ? .dark : .light)
    }
}

// MARK: - Pixel-Perfect Showcase Main Popup View

struct ShowcaseMainPopup: View {
    var isDark: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 8) {
                GlideTrackpadIcon(size: 24)
                Text("Glide")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(isDark ? .white : .black)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 12)

            // Top Status Card (4 Sliders)
            VStack(spacing: 12) {
                // Brightness
                SliderCardRow(
                    title: "BRIGHTNESS",
                    icon: "sun.max.fill",
                    percentage: "75%",
                    fillRatio: 0.75,
                    accentColor: Color(red: 0.95, green: 0.58, blue: 0.15),
                    isDark: isDark
                )

                // Volume
                SliderCardRow(
                    title: "VOLUME",
                    icon: "speaker.wave.2.fill",
                    percentage: "60%",
                    fillRatio: 0.60,
                    accentColor: Color(red: 0.2, green: 0.55, blue: 0.95),
                    isDark: isDark
                )

                // Keyboard
                SliderCardRow(
                    title: "KEYBOARD",
                    icon: "keyboard.fill",
                    percentage: "85%",
                    fillRatio: 0.85,
                    accentColor: Color(red: 0.15, green: 0.75, blue: 0.85),
                    isDark: isDark
                )

                // Warmth
                SliderCardRow(
                    title: "WARMTH",
                    icon: "sun.horizon.fill",
                    percentage: "50%",
                    fillRatio: 0.50,
                    accentColor: Color(red: 1.0, green: 0.58, blue: 0.16),
                    isDark: isDark
                )
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 16)
            .padding(.bottom, 12)

            // Middle Feature Rows
            VStack(spacing: 13) {
                // Edge Slide Gestures Row
                HStack(spacing: 10) {
                    Image(systemName: "slider.vertical.3")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.glideAccent)
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Edge Slide Gestures")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(isDark ? .white : .black)
                        Text("L: Brightness • R: Volume • T: Keyboard • B: Warmth")
                            .font(.system(size: 11))
                            .foregroundColor(isDark ? .white.opacity(0.60) : .secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(isDark ? .white.opacity(0.50) : .secondary)
                }

                // Corner Double-Taps Row
                HStack(spacing: 10) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.glideAccent)
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Corner Double-Taps")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(isDark ? .white : .black)
                        Text("Mic, Volume, Media & Lock")
                            .font(.system(size: 11))
                            .foregroundColor(isDark ? .white.opacity(0.60) : .secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(isDark ? .white.opacity(0.50) : .secondary)
                }

                // Haptic Feedback Row
                HStack(spacing: 10) {
                    Image(systemName: "waveform")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.glideAccent)
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Haptic Feedback")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(isDark ? .white : .black)
                        Text("Clicks as you slide")
                            .font(.system(size: 11))
                            .foregroundColor(isDark ? .white.opacity(0.60) : .secondary)
                    }

                    Spacer()

                    Text("Strong")
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.06))
                        )
                        .foregroundColor(isDark ? .white : .black)
                }

                Divider()
                    .padding(.vertical, 2)

                // Sensitivity Slider
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Image(systemName: "gauge.with.needle")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 28, height: 28)
                            .background(Color.glideAccent)
                            .clipShape(Circle())

                        Text("Sensitivity")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(isDark ? .white : .black)

                        Spacer()

                        Text("1.0×")
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .foregroundColor(isDark ? .white : .black)
                    }

                    StepSliderMock(fillRatio: 0.50, isDark: isDark)
                        .padding(.leading, 38)
                }

                // Edge Width Slider
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.left.and.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 28, height: 28)
                            .background(Color.glideAccent)
                            .clipShape(Circle())

                        Text("Edge Width")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(isDark ? .white : .black)

                        Spacer()

                        Text("6%")
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .foregroundColor(isDark ? .white : .black)
                    }

                    StepSliderMock(fillRatio: 0.35, isDark: isDark)
                        .padding(.leading, 38)
                }
            }
            .padding(.horizontal, 16)

            Spacer()

            Divider()

            // Footer
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 13))
                    Text("Settings")
                        .font(.system(size: 13, weight: .medium))

                    Text("⌘,")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(isDark ? .white.opacity(0.60) : .secondary)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1.5)
                        .background(isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 3.5, style: .continuous))
                }
                .foregroundColor(isDark ? .white : .black)

                Spacer()

                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 15))
                    .foregroundColor(isDark ? .white.opacity(0.65) : .secondary)

                Image(systemName: "power")
                    .font(.system(size: 14))
                    .foregroundColor(isDark ? .white.opacity(0.65) : .secondary)
                    .padding(.leading, 10)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}

// MARK: - Pixel-Perfect Showcase Settings View

struct ShowcaseSettingsView: View {
    var isDark: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 8) {
                GlideTrackpadIcon(size: 24)
                Text("Settings")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(isDark ? .white : .black)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 12)

            VStack(alignment: .leading, spacing: 14) {
                // Section: Edge Slide Gestures
                VStack(alignment: .leading, spacing: 8) {
                    Text("Edge Slide Gestures")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(isDark ? .white.opacity(0.85) : .secondary)

                    VStack(spacing: 8) {
                        SettingsPickerRowMock(icon: "sun.max.fill", title: "Left Edge", value: "Brightness", color: .orange, isDark: isDark)
                        SettingsPickerRowMock(icon: "speaker.wave.3.fill", title: "Right Edge", value: "Volume", color: .blue, isDark: isDark)
                        SettingsPickerRowMock(icon: "keyboard.fill", title: "Top Edge", value: "Keyboard Light", color: .cyan, isDark: isDark)
                        SettingsPickerRowMock(icon: "sun.horizon.fill", title: "Bottom Edge", value: "Night Shift", color: Color(red: 1.0, green: 0.58, blue: 0.16), isDark: isDark)
                    }
                }

                Divider()

                // Section: Corner Double-Taps
                VStack(alignment: .leading, spacing: 8) {
                    Text("Corner Double-Taps")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(isDark ? .white.opacity(0.85) : .secondary)

                    VStack(spacing: 8) {
                        SettingsPickerRowMock(icon: "mic.slash.fill", title: "Top-Left", value: "Mute Mic", color: .red, isDark: isDark)
                        SettingsPickerRowMock(icon: "speaker.slash.fill", title: "Top-Right", value: "Mute Volume", color: .blue, isDark: isDark)
                        SettingsPickerRowMock(icon: "playpause.fill", title: "Bottom-Left", value: "Play / Pause", color: Color.glideAccent, isDark: isDark)
                        SettingsPickerRowMock(icon: "lock.fill", title: "Bottom-Right", value: "Lock Screen", color: .yellow, isDark: isDark)
                    }
                }

                Divider()

                // Section: While Sliding
                VStack(alignment: .leading, spacing: 8) {
                    Text("While Sliding")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(isDark ? .white.opacity(0.85) : .secondary)

                    VStack(spacing: 8) {
                        SettingsToggleRowMock(icon: "location.north.fill", title: "Freeze Cursor", subtitle: "Pointer stays put while sliding", isOn: true, isDark: isDark)
                        SettingsToggleRowMock(icon: "dial.low.fill", title: "Fine Control", subtitle: "Hold ⇧ ⌥ for quarter steps", isOn: true, isDark: isDark)
                        SettingsToggleRowMock(icon: "macwindow.on.rectangle", title: "Visual Overlay HUD", subtitle: "Floating bezel indicator on screen", isOn: true, isDark: isDark)
                    }
                }
            }
            .padding(.horizontal, 16)

            Spacer()

            Divider()

            // Footer
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .bold))
                    Text("Back")
                        .font(.system(size: 13, weight: .medium))

                    Text("⌘,")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(isDark ? .white.opacity(0.60) : .secondary)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1.5)
                        .background(isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 3.5, style: .continuous))
                }
                .foregroundColor(isDark ? .white : .black)

                Spacer()

                Text("Version 1.0.0")
                    .font(.system(size: 11))
                    .foregroundColor(isDark ? .white.opacity(0.60) : .secondary)

                Spacer()

                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 15))
                    .foregroundColor(isDark ? .white.opacity(0.65) : .secondary)

                Image(systemName: "power")
                    .font(.system(size: 14))
                    .foregroundColor(isDark ? .white.opacity(0.65) : .secondary)
                    .padding(.leading, 10)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}

// MARK: - Helper Mock Rows for Showcase

struct SliderCardRow: View {
    let title: String
    let icon: String
    let percentage: String
    let fillRatio: CGFloat
    let accentColor: Color
    let isDark: Bool

    var body: some View {
        VStack(spacing: 5) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(accentColor)
                    Text(title)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(isDark ? .white.opacity(0.65) : .secondary)
                }
                Spacer()
                Text(percentage)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(isDark ? .white : .black)
            }

            // Slider Track
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08))
                        .frame(height: 18)

                    Capsule()
                        .fill(accentColor)
                        .frame(width: geo.size.width * fillRatio, height: 18)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 16, height: 16)
                        .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)
                        .offset(x: max(2, (geo.size.width * fillRatio) - 18))
                }
            }
            .frame(height: 18)
        }
    }
}

struct StepSliderMock: View {
    let fillRatio: CGFloat
    let isDark: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(isDark ? Color.white.opacity(0.15) : Color.black.opacity(0.10))
                    .frame(height: 4)

                Capsule()
                    .fill(Color.glideAccent)
                    .frame(width: geo.size.width * fillRatio, height: 4)

                Circle()
                    .fill(Color.white)
                    .frame(width: 14, height: 14)
                    .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)
                    .offset(x: max(0, (geo.size.width * fillRatio) - 7))
            }
        }
        .frame(height: 14)
    }
}

struct SettingsPickerRowMock: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    let isDark: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 20, height: 20)
                .background(color)
                .clipShape(Circle())

            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(isDark ? .white : .black)

            Spacer()

            Text(value)
                .font(.system(size: 11, weight: .medium))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.06))
                )
                .foregroundColor(isDark ? .white : .black)
        }
    }
}

struct SettingsToggleRowMock: View {
    let icon: String
    let title: String
    let subtitle: String
    let isOn: Bool
    let isDark: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 20, height: 20)
                .background(Color.glideAccent)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isDark ? .white : .black)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(isDark ? .white.opacity(0.65) : .secondary)
            }

            Spacer()

            // Toggle switch mock
            Capsule()
                .fill(isOn ? Color.glideAccent : Color.gray.opacity(0.4))
                .frame(width: 32, height: 18)
                .overlay(
                    Circle()
                        .fill(Color.white)
                        .frame(width: 14, height: 14)
                        .padding(.trailing, isOn ? -7 : 7)
                )
        }
    }
}

// MARK: - Hero Showcase Marketing View

struct HeroShowcaseView: View {
    var body: some View {
        ZStack {
            // Background deep ambient gradient
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.04, blue: 0.09),
                    Color(red: 0.10, green: 0.08, blue: 0.17),
                    Color(red: 0.04, green: 0.03, blue: 0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Ambient background glow circles
            Circle()
                .fill(Color.glideAccent.opacity(0.20))
                .blur(radius: 130)
                .frame(width: 650, height: 650)
                .offset(x: -320, y: -100)

            Circle()
                .fill(Color(red: 0.98, green: 0.55, blue: 0.12).opacity(0.16))
                .blur(radius: 140)
                .frame(width: 550, height: 550)
                .offset(x: 420, y: 150)

            // Content
            VStack(spacing: 36) {
                // Header Branding
                VStack(spacing: 12) {
                    HStack(spacing: 14) {
                        GlideTrackpadIcon(size: 46)
                        Text("Glide")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }

                    Text("MacBook Trackpad Edge Gestures for Brightness, Volume, Keyboard & Night Shift")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundColor(.white.opacity(0.85))

                    // Feature Badges
                    HStack(spacing: 12) {
                        HeroBadge(icon: "checkmark.shield.fill", text: "Zero Permissions", color: .green)
                        HeroBadge(icon: "bolt.fill", text: "Zero Dependencies", color: .orange)
                        HeroBadge(icon: "feather.fill", text: "< 1 MB Disk", color: .cyan)
                        HeroBadge(icon: "battery.100.bolt", text: "0.0% Idle CPU", color: .purple)
                    }
                    .padding(.top, 4)
                }

                // Main Showcase Grid (Balanced 3-Column Layout)
                HStack(alignment: .top, spacing: 32) {
                    // Column 1: Menu Bar Main Popup
                    VStack(spacing: 8) {
                        Text("MENU BAR CONTROLS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white.opacity(0.60))
                            .tracking(1.4)

                        PopoverContainerView(isDark: true) {
                            ShowcaseMainPopup(isDark: true)
                        }
                        .scaleEffect(0.90)
                    }

                    // Column 2: Settings Panel
                    VStack(spacing: 8) {
                        Text("CUSTOMIZATION SETTINGS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white.opacity(0.60))
                            .tracking(1.4)

                        PopoverContainerView(isDark: true) {
                            ShowcaseSettingsView(isDark: true)
                        }
                        .scaleEffect(0.90)
                    }

                    // Column 3: Floating HUD Bezel Overlays & Edge Explanation
                    VStack(alignment: .leading, spacing: 16) {
                        Text("SCREEN-AWARE FLOATING HUDS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white.opacity(0.60))
                            .tracking(1.4)

                        VStack(spacing: 12) {
                            HUDShowcaseRow(type: .brightness, value: 0.75)
                            HUDShowcaseRow(type: .volume, value: 0.60)
                            HUDShowcaseRow(type: .keyboardBacklight, value: 0.85)
                            HUDShowcaseRow(type: .nightShift, value: 0.50)
                            HUDShowcaseRow(type: .microphone(isMuted: true), value: 0.0)
                        }
                        .scaleEffect(0.95)

                        Text("TRACKPAD EDGE RAILS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white.opacity(0.60))
                            .tracking(1.4)
                            .padding(.top, 4)

                        // 2x2 Grid for Edge Mapping Schematic
                        VStack(spacing: 8) {
                            HStack(spacing: 8) {
                                EdgeMappingCard(edge: "Left Edge", action: "Display Brightness", icon: "sun.max.fill", color: Color.orange)
                                EdgeMappingCard(edge: "Right Edge", action: "System Volume", icon: "speaker.wave.3.fill", color: Color.blue)
                            }
                            HStack(spacing: 8) {
                                EdgeMappingCard(edge: "Top Edge", action: "Keyboard Light", icon: "keyboard.fill", color: Color.cyan)
                                EdgeMappingCard(edge: "Bottom Edge", action: "Night Shift Warmth", icon: "sun.horizon.fill", color: Color(red: 1.0, green: 0.58, blue: 0.16))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
        }
        .frame(width: 1600, height: 900)
        .preferredColorScheme(.dark)
    }
}

struct HeroBadge: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(color)
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.9))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.08))
                .overlay(
                    Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
        )
    }
}

struct HUDShowcaseRow: View {
    let type: GestureIndicatorType
    let value: Float

    var body: some View {
        let model = GestureOverlayModel()
        model.type = type
        model.value = value
        if case .microphone(let isMuted) = type {
            model.isMuted = isMuted
        }

        return GestureOverlayView(model: model)
    }
}

struct EdgeMappingCard: View {
    let edge: String
    let action: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(color)
                Text(edge)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.85))
            }
            Text(action)
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.65))
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(width: 155, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(color.opacity(0.35), lineWidth: 1)
                )
        )
    }
}
