import SwiftUI
import AppKit

/// Dedicated About window for Glide.
public struct AboutView: View {
    var onClose: () -> Void
    @ObservedObject private var updateChecker = UpdateChecker.shared
    @State private var showQuitConfirmation: Bool = false
    private var config = GestureConfiguration.shared

    public init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    private var colorScheme: ColorScheme? {
        switch config.appearanceMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    public var body: some View {
        VStack(spacing: 14) {
            // App Icon
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 72, height: 72)
                .cornerRadius(16)
                .shadow(color: Color.glideAccent.opacity(0.35), radius: 10, x: 0, y: 4)
                .padding(.top, 4)

            // Title & Version
            VStack(spacing: 4) {
                Text("Glide")
                    .font(.system(size: 22, weight: .bold))

                HStack(spacing: 6) {
                    Text("Version \(updateChecker.currentVersion)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)

                    Text("•")
                        .foregroundColor(.secondary.opacity(0.4))

                    Button(action: {
                        updateChecker.checkForUpdates(explicit: true)
                    }) {
                        HStack(spacing: 3) {
                            if updateChecker.isChecking {
                                ProgressView()
                                    .scaleEffect(0.55)
                                    .frame(width: 10, height: 10)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            Text(updateChecker.isChecking ? "Checking…" : "Check for Updates")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(Color.glideAccent)
                    }
                    .buttonStyle(.plain)
                    .disabled(updateChecker.isChecking)
                }

                Text("Trackpad Edge Gestures & Multi-Touch Controls")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
                    .padding(.top, 2)
            }

            // Feature Highlights Card
            VStack(spacing: 9) {
                FeatureRow(
                    icon: "slider.horizontal.3",
                    iconColor: Color(red: 0.95, green: 0.58, blue: 0.15),
                    title: "Edge Slide Gestures",
                    subtitle: "Brightness, Volume, Keyboard Backlight & Warmth"
                )

                FeatureRow(
                    icon: "hand.tap.fill",
                    iconColor: Color(red: 0.20, green: 0.55, blue: 0.95),
                    title: "Corner & 3-Finger Taps",
                    subtitle: "Mic mute, media playback, audio device & lock screen"
                )

                FeatureRow(
                    icon: "waveform",
                    iconColor: Color(red: 0.62, green: 0.38, blue: 0.95),
                    title: "Force Touch & HUD",
                    subtitle: "50% midpoint detent click, boundary bumps & bezel overlay"
                )

                FeatureRow(
                    icon: "checkmark.shield.fill",
                    iconColor: Color(red: 0.20, green: 0.76, blue: 0.55),
                    title: "Zero Permissions",
                    subtitle: "100% private native multitouch — no Accessibility needed"
                )
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.primary.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                    )
            )

            // Links (Creator & GitHub)
            HStack(spacing: 10) {
                LinkPill(
                    icon: "globe",
                    title: "anshulgarg.in",
                    url: "https://anshulgarg.in/"
                )

                LinkPill(
                    icon: "chevron.left.forwardslash.chevron.right",
                    title: "GitHub",
                    url: "https://github.com/anshulg8/glide"
                )
            }
            .padding(.top, 2)

            // Close button
            Button(action: onClose) {
                Text("Close")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 88, height: 28)
                    .background(Color.glideAccent)
                    .cornerRadius(7)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.defaultAction)
            .padding(.top, 4)
            .padding(.bottom, 4)
        }
        .tint(Color.glideAccent)
        .preferredColorScheme(colorScheme)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(width: 380)
        .alert("Quit Glide?", isPresented: $showQuitConfirmation) {
            Button("Quit Glide", role: .destructive) {
                NSApp.terminate(nil)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Trackpad edge gestures will stop working until you relaunch Glide.")
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("GlideRequestQuitConfirmation"))) { _ in
            showQuitConfirmation = true
        }
    }
}

private struct FeatureRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(iconColor)
                .frame(width: 20, height: 20)

            VStack(alignment: .leading, spacing: 1.5) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.primary)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

private struct LinkPill: View {
    let icon: String
    let title: String
    let url: String

    var body: some View {
        Button(action: {
            if let link = URL(string: url) {
                NSWorkspace.shared.open(link)
            }
        }) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(Color.glideAccent)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Color.glideAccent.opacity(0.10))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
