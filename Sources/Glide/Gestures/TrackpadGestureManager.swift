import Foundation
import AppKit
import CoreGraphics

public final class TrackpadGestureManager {
    public static let shared = TrackpadGestureManager()

    private enum ControlType {
        case brightness
        case volume
    }

    public enum TrackpadCorner: String {
        case topLeft
        case topRight
        case bottomLeft
        case bottomRight
    }

    private struct ActiveGesture {
        let control: ControlType
        let touchID: Int32
        let startX: Float
        let startY: Float
        var lastX: Float
        var lastY: Float
        var hasEngaged: Bool
        var lastHapticValue: Float
        let isCornerStart: Bool
        let initialCorner: TrackpadCorner?
        let touchStartTime: TimeInterval
    }

    private struct TapRecord {
        let time: TimeInterval
        let x: Float
        let y: Float
        let corner: TrackpadCorner
    }

    private let bridge = MultitouchSupportBridge()
    private let brightnessController = BrightnessController.shared
    private let volumeController = VolumeController.shared
    private let config = GestureConfiguration.shared

    private let queue = DispatchQueue(label: "in.anshulgarg.glide.gestures", qos: .userInteractive)
    private var activeGesture: ActiveGesture?
    private var lastTapRecord: TapRecord?

    /// State for freezing the mouse cursor during edge sliding
    private var isCursorFrozen: Bool = false
    private var frozenCursorLocation: CGPoint? = nil

    /// Minimum vertical movement before gesture engages (prevents accidental taps/clicks)
    private let engagementThreshold: Float = 0.008
    /// Scaling multiplier for natural feel across the physical trackpad height
    private let baseGain: Float = 1.4

    private init() {}

    deinit {
        unfreezeCursorIfNeeded()
    }

    public var isAvailable: Bool {
        bridge.isAvailable
    }

    public func start() {
        guard bridge.isAvailable else {
            NSLog("[Glide] MultitouchSupportBridge is not available on this system.")
            return
        }

        let started = bridge.start { [weak self] touches in
            self?.processFrame(touches)
        }

        if started {
            NSLog("[Glide] TrackpadGestureManager started successfully.")
        } else {
            NSLog("[Glide] TrackpadGestureManager failed to start bridge.")
        }
    }

    public func stop() {
        bridge.stop()
        queue.sync {
            cancelGesture()
        }
        NSLog("[Glide] TrackpadGestureManager stopped.")
    }

    // MARK: - Cursor Freeze

    private func currentCursorLocation() -> CGPoint {
        if let loc = CGEvent(source: nil)?.location {
            return loc
        }
        let mouseLoc = NSEvent.mouseLocation
        let screenHeight = NSScreen.screens.first?.frame.height ?? 1080
        return CGPoint(x: mouseLoc.x, y: screenHeight - mouseLoc.y)
    }

    private func freezeCursor() {
        guard !isCursorFrozen else { return }
        let loc = currentCursorLocation()
        frozenCursorLocation = loc
        CGAssociateMouseAndMouseCursorPosition(0)
        CGWarpMouseCursorPosition(loc)
        isCursorFrozen = true
    }

    private func unfreezeCursorIfNeeded() {
        guard isCursorFrozen else { return }
        if let loc = frozenCursorLocation {
            CGWarpMouseCursorPosition(loc)
        }
        CGAssociateMouseAndMouseCursorPosition(1)
        isCursorFrozen = false
        frozenCursorLocation = nil
    }

    private func cancelGesture() {
        activeGesture = nil
        unfreezeCursorIfNeeded()
    }

    // MARK: - Frame Processing

    private func processFrame(_ touches: [MTTouch]) {
        queue.async { [weak self] in
            guard let self else { return }
            self.handleTouches(touches)
        }
    }

    private func handleTouches(_ touches: [MTTouch]) {
        // Enforce pinned cursor position on every single frame while frozen
        if isCursorFrozen, let loc = frozenCursorLocation {
            CGWarpMouseCursorPosition(loc)
        }

        let edgeWidth = Float(config.edgeZoneWidth)

        if var gesture = activeGesture {
            let tracked = touches.first(where: { $0.identifier == gesture.touchID })

            // Finger lifted (state 0 / 5 / 7) OR finger disappeared from the frame callback
            let isLifted = (tracked == nil) || (tracked!.state == 0 || tracked!.state >= 5)
            if isLifted {
                let now = ProcessInfo.processInfo.systemUptime
                let touchDuration = now - gesture.touchStartTime
                let endX = tracked?.normalized.position.x ?? gesture.lastX
                let endY = tracked?.normalized.position.y ?? gesture.lastY
                let totalTravel = hypot(endX - gesture.startX, endY - gesture.startY)

                let isDefiniteTap = gesture.isCornerStart && touchDuration < 0.45 && totalTravel < 0.08
                if isDefiniteTap || !gesture.hasEngaged {
                    checkCornerTap(x: endX, y: endY, initialCorner: gesture.initialCorner)
                }
                cancelGesture()
                return
            }

            guard let touch = tracked else {
                cancelGesture()
                return
            }

            // Check if user is doing a deliberate multi-finger gesture in the body of the trackpad
            let centerTouches = touches.filter { t in
                t.identifier != gesture.touchID &&
                t.state == 4 &&
                t.normalized.position.x > (edgeWidth * 1.5) &&
                t.normalized.position.x < (1.0 - (edgeWidth * 1.5))
            }
            if centerTouches.count >= 2 {
                cancelGesture()
                return
            }

            let x = touch.normalized.position.x
            let y = touch.normalized.position.y
            gesture.lastX = x

            if !gesture.hasEngaged {
                let verticalMovement = abs(y - gesture.startY)
                let inwardMovement: Float = (gesture.startX < 0.5) ? (x - gesture.startX) : (gesture.startX - x)

                // If user drifted inward into main trackpad area before vertical movement,
                // cancel edge lock ONLY if this was not a corner start.
                if !gesture.isCornerStart && inwardMovement > 0.05 {
                    cancelGesture()
                    return
                }

                if verticalMovement >= engagementThreshold {
                    gesture.hasEngaged = true
                    gesture.lastY = y
                    activeGesture = gesture

                    // Physical Force Touch click upon engagement (Actuation ID 6)
                    if config.isHapticFeedbackEnabled {
                        bridge.performHaptic(actuationID: 6)
                    }
                }
            }

            if gesture.hasEngaged {
                let deltaY = y - gesture.lastY
                gesture.lastY = y

                if abs(deltaY) > 0.0001 {
                    // Check for Fine Control: ⇧ Shift or ⌥ Option
                    let flags = CGEventSource.flagsState(.combinedSessionState)
                    let isFineControlModifier = flags.contains(.maskShift) || flags.contains(.maskAlternate)
                    let fineMultiplier: Float = (config.isFineControlEnabled && isFineControlModifier) ? 0.25 : 1.0

                    switch gesture.control {
                    case .brightness:
                        guard config.isBrightnessEnabled else { return }
                        let sensitivity = Float(config.brightnessSensitivity)
                        let delta = deltaY * sensitivity * baseGain * fineMultiplier
                        let newBrightness = brightnessController.adjustBrightness(by: delta)

                        // Ratchet micro-tick for every ~3.5% adjustment (Actuation ID 1)
                        if abs(newBrightness - gesture.lastHapticValue) >= 0.035 {
                            gesture.lastHapticValue = newBrightness
                            if config.isHapticFeedbackEnabled {
                                bridge.performHaptic(actuationID: 1)
                            }
                        }

                        if config.showOverlay {
                            DispatchQueue.main.async {
                                GestureOverlayController.shared.show(type: .brightness, value: newBrightness)
                            }
                        }

                    case .volume:
                        guard config.isVolumeEnabled else { return }
                        let sensitivity = Float(config.volumeSensitivity)
                        let delta = deltaY * sensitivity * baseGain * fineMultiplier
                        let newVolume = volumeController.adjustVolume(by: delta)
                        let isMuted = volumeController.isMuted()

                        // Ratchet micro-tick for every ~3.5% adjustment (Actuation ID 1)
                        if abs(newVolume - gesture.lastHapticValue) >= 0.035 {
                            gesture.lastHapticValue = newVolume
                            if config.isHapticFeedbackEnabled {
                                bridge.performHaptic(actuationID: 1)
                            }
                        }

                        if config.showOverlay {
                            DispatchQueue.main.async {
                                GestureOverlayController.shared.show(type: .volume, value: newVolume, isMuted: isMuted)
                            }
                        }
                    }
                }

                activeGesture = gesture
            }
        } else {
            // Idle state: Check if a finger lands strictly within the edge activation zone or a configured corner
            let physicalTouches = touches.filter { $0.state >= 2 && $0.state <= 4 }
            guard physicalTouches.count >= 1 && physicalTouches.count <= 2 else { return }

            let isConfiguredCorner: (MTTouch) -> Bool = { [weak self] t in
                guard let self else { return false }
                let px = t.normalized.position.x
                let py = t.normalized.position.y
                guard let c = self.cornerFor(x: px, y: py, edgeWidth: edgeWidth) else { return false }
                return self.actionFor(corner: c) != .none
            }

            guard let touch = physicalTouches.first(where: {
                $0.normalized.position.x <= edgeWidth ||
                $0.normalized.position.x >= (1.0 - edgeWidth) ||
                isConfiguredCorner($0)
            }) else { return }

            let x = touch.normalized.position.x
            let y = touch.normalized.position.y

            let detectedCorner = cornerFor(x: x, y: y, edgeWidth: edgeWidth)
            let isCornerActionConfigured = detectedCorner.map { actionFor(corner: $0) != .none } ?? false

            // Check if modifier key is required
            if config.requireModifier && !isCornerActionConfigured {
                let flags = CGEventSource.flagsState(.combinedSessionState)
                let hasRequiredModifier = flags.contains(.maskAlternate) || flags.contains(.maskSecondaryFn)
                if !hasRequiredModifier {
                    return
                }
            }

            // Check Active Height Zone mode
            let heightMode = config.edgeZoneHeightMode
            if !isCornerActionConfigured {
                if heightMode == 1 && y > 0.55 { return }
                if heightMode == 2 && y > 0.30 { return }
            }

            let isLeft = x <= 0.5
            let isSwap = config.isSwapSides

            // Determine target control based on edge side and swap setting
            let targetControl: ControlType
            if isLeft {
                targetControl = isSwap ? .volume : .brightness
            } else {
                targetControl = isSwap ? .brightness : .volume
            }

            let isEnabled = (targetControl == .brightness) ? config.isBrightnessEnabled : config.isVolumeEnabled
            guard isEnabled || isCornerActionConfigured else { return }

            let initialValue = (targetControl == .brightness) ? brightnessController.currentBrightness() : volumeController.currentVolume()

            let now = ProcessInfo.processInfo.systemUptime
            activeGesture = ActiveGesture(
                control: targetControl,
                touchID: touch.identifier,
                startX: x,
                startY: y,
                lastX: x,
                lastY: y,
                hasEngaged: false,
                lastHapticValue: initialValue,
                isCornerStart: isCornerActionConfigured,
                initialCorner: detectedCorner,
                touchStartTime: now
            )

            // Freeze cursor immediately so the pointer stays rock-solid
            if config.isCursorFreezeEnabled {
                freezeCursor()
            }
        }
    }

    // MARK: - Corner Detection & Tap Handling

    private func cornerFor(x: Float, y: Float, edgeWidth: Float) -> TrackpadCorner? {
        // Generous corner zone: 16% width, 35% height
        let cornerW: Float = max(edgeWidth * 2.0, 0.16)
        let isLeft = x <= cornerW
        let isRight = x >= (1.0 - cornerW)
        let isTop = y >= 0.65
        let isBottom = y <= 0.35

        if isTop && isLeft { return .topLeft }
        if isTop && isRight { return .topRight }
        if isBottom && isLeft { return .bottomLeft }
        if isBottom && isRight { return .bottomRight }
        return nil
    }

    private func actionFor(corner: TrackpadCorner) -> CornerAction {
        switch corner {
        case .topLeft: return config.topLeftAction
        case .topRight: return config.topRightAction
        case .bottomLeft: return config.bottomLeftAction
        case .bottomRight: return config.bottomRightAction
        }
    }

    private func checkCornerTap(x: Float, y: Float, initialCorner: TrackpadCorner?) {
        let edgeWidth = Float(config.edgeZoneWidth)
        guard let corner = initialCorner ?? cornerFor(x: x, y: y, edgeWidth: edgeWidth) else { return }
        let action = actionFor(corner: corner)
        guard action != .none else { return }

        let now = ProcessInfo.processInfo.systemUptime
        if let last = lastTapRecord {
            let dt = now - last.time
            if dt >= 0.04 && dt <= 0.50 && last.corner == corner {
                // Second tap detected on the same corner within 500ms -> Execute action!
                lastTapRecord = nil
                SystemActionController.shared.execute(action)

                if config.isHapticFeedbackEnabled {
                    bridge.performHaptic(actuationID: 6)
                }
                NSLog("[Glide] Corner tap executed: \(action.displayName) at \(corner)")
                return
            }
        }

        lastTapRecord = TapRecord(time: now, x: x, y: y, corner: corner)
    }
}

