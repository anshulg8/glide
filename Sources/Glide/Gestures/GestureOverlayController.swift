import AppKit
import SwiftUI

public enum GestureIndicatorType {
    case brightness
    case volume
    case keyboardBacklight
    case nightShift
    case microphone(isMuted: Bool)
    case media(title: String, icon: String)
    case audioDevice(isOutput: Bool, deviceName: String, icon: String, index: Int, total: Int, isCommitted: Bool)
}

final class GestureOverlayModel: ObservableObject {
    @Published var type: GestureIndicatorType = .brightness
    @Published var value: Float = 0.5
    @Published var isMuted: Bool = false
    @Published var mediaTitle: String = ""
    @Published var mediaIcon: String = ""
}

struct GestureOverlayView: View {
    @ObservedObject var model: GestureOverlayModel

    var isDiscreteAction: Bool {
        switch model.type {
        case .microphone, .media, .audioDevice: return true
        default: return false
        }
    }

    var iconName: String {
        switch model.type {
        case .brightness:
            return model.value < 0.25 ? "sun.min.fill" : "sun.max.fill"
        case .volume:
            if model.isMuted || model.value <= 0.001 {
                return "speaker.slash.fill"
            } else if model.value < 0.33 {
                return "speaker.wave.1.fill"
            } else if model.value < 0.66 {
                return "speaker.wave.2.fill"
            } else {
                return "speaker.wave.3.fill"
            }
        case .keyboardBacklight:
            return "keyboard.fill"
        case .nightShift:
            return "sun.horizon.fill"
        case .microphone(let isMuted):
            return isMuted ? "mic.slash.fill" : "mic.fill"
        case .media(_, let icon):
            return icon
        case .audioDevice(_, _, let icon, _, _, _):
            return icon
        }
    }

    var accentColor: Color {
        switch model.type {
        case .brightness:
            return Color.orange
        case .volume:
            return Color.blue
        case .keyboardBacklight:
            return Color(red: 0.35, green: 0.78, blue: 0.98) // Light Sky Blue
        case .nightShift:
            return Color(red: 1.0, green: 0.58, blue: 0.16) // Sunset Amber
        case .microphone(let isMuted):
            return isMuted ? Color.red : Color.green
        case .media:
            return Color.glideAccent
        case .audioDevice(let isOutput, _, _, _, _, let isCommitted):
            if isCommitted {
                return Color.green
            }
            return isOutput ? Color.cyan : Color.indigo
        }
    }

    var title: String {
        switch model.type {
        case .brightness: return "Brightness"
        case .volume: return model.isMuted ? "Muted" : "Volume"
        case .keyboardBacklight: return "Keyboard"
        case .nightShift: return "Night Shift"
        case .microphone(let isMuted): return isMuted ? "Muted" : "Active"
        case .media(let title, _): return title
        case .audioDevice(_, let deviceName, _, _, _, _): return deviceName
        }
    }

    var subtitle: String {
        switch model.type {
        case .brightness: return "Brightness"
        case .volume: return "Volume"
        case .keyboardBacklight: return "Keyboard Light"
        case .nightShift: return "Display Warmth"
        case .microphone: return "Microphone"
        case .media: return "Media"
        case .audioDevice(let isOutput, _, _, _, _, let isCommitted):
            if isCommitted {
                return isOutput ? "Audio Output Connected" : "Microphone Connected"
            }
            return isOutput ? "Audio Output" : "Microphone"
        }
    }

    var body: some View {
        Group {
            if isDiscreteAction {
                HStack(spacing: 14) {
                    Image(systemName: iconName)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(accentColor)
                        .frame(width: 26, height: 26)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(subtitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.secondary)
                        Text(title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    Spacer()

                    if case .audioDevice(_, _, _, let index, let total, let isCommitted) = model.type {
                        if isCommitted {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.green)
                        } else {
                            Text("\(index)/\(total)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.primary.opacity(0.08)))
                        }
                    }
                }
            } else {
                HStack(spacing: 14) {
                    Image(systemName: iconName)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(accentColor)
                        .frame(width: 26, height: 26)

                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(title)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(Int(round(model.value * 100)))%")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(.primary)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.primary.opacity(0.12))
                                    .frame(height: 6)

                                Capsule()
                                    .fill(accentColor)
                                    .frame(width: max(6, geo.size.width * CGFloat(max(0, min(1, model.value)))), height: 6)
                            }
                        }
                        .frame(height: 6)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(width: 220, height: 58)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.25), radius: 14, x: 0, y: 6)
        }
    }
}

@MainActor
public final class GestureOverlayController {
    public static let shared = GestureOverlayController()

    private var panel: NSPanel?
    private var model = GestureOverlayModel()
    private var dismissWorkItem: DispatchWorkItem?

    private init() {
        setupPanel()
    }

    private func setupPanel() {
        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 220, height: 58),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .statusBar
        p.isFloatingPanel = true
        p.hidesOnDeactivate = false
        p.ignoresMouseEvents = true
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let hosting = NSHostingView(rootView: GestureOverlayView(model: model))
        hosting.frame = NSRect(x: 0, y: 0, width: 220, height: 58)
        p.contentView = hosting
        self.panel = p
    }

    public func show(type: GestureIndicatorType, value: Float, isMuted: Bool = false) {
        guard GestureConfiguration.shared.showOverlay else { return }

        model.type = type
        model.value = value
        model.isMuted = isMuted
        presentPanel()
    }

    public func showMic(isMuted: Bool) {
        guard GestureConfiguration.shared.showOverlay else { return }
        model.type = .microphone(isMuted: isMuted)
        model.isMuted = isMuted
        presentPanel()
    }

    public func showMedia(title: String, icon: String) {
        guard GestureConfiguration.shared.showOverlay else { return }
        model.type = .media(title: title, icon: icon)
        model.mediaTitle = title
        model.mediaIcon = icon
        presentPanel()
    }

    public func showAudioDevice(isOutput: Bool, deviceName: String, icon: String, index: Int, total: Int, isCommitted: Bool) {
        guard GestureConfiguration.shared.showOverlay else { return }
        model.type = .audioDevice(
            isOutput: isOutput,
            deviceName: deviceName,
            icon: icon,
            index: index,
            total: total,
            isCommitted: isCommitted
        )
        presentPanel()
    }

    private func presentPanel() {
        guard let panel else { return }

        // Position overlay on screen that contains the mouse pointer
        let mouseLoc = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLoc, $0.frame, false) })
            ?? NSScreen.main
            ?? NSScreen.screens.first

        if let frame = screen?.visibleFrame {
            let x = frame.midX - (220 / 2)
            let y = frame.minY + 90
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }

        dismissWorkItem?.cancel()
        dismissWorkItem = nil

        // Set opacity to 1.0 immediately and order front
        panel.alphaValue = 1.0
        panel.orderFrontRegardless()

        let item = DispatchWorkItem { [weak self] in
            guard let self, let p = self.panel else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.25
                p.animator().alphaValue = 0.0
            }, completionHandler: {
                if p.alphaValue == 0.0 {
                    p.orderOut(nil)
                    p.alphaValue = 1.0
                }
            })
        }
        self.dismissWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: item)
    }
}

