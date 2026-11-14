import Foundation
import AppKit
import CoreGraphics

public final class TrackpadGestureManager {
    public static let shared = TrackpadGestureManager()

    public enum TrackpadCorner: String {
        case topLeft
        case topRight
        case bottomLeft
        case bottomRight
    }

    public enum TrackpadEdge: String {
        case left
        case right
        case top
        case bottom
    }

    private struct ActiveGesture {
        var action: EdgeAction
        var isHorizontal: Bool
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
        var audioDevices: [AudioDevice] = []
        var selectedAudioIndex: Int = 0
        var audioAccumulatedDelta: Float = 0.0
        var hasHitMinBoundary: Bool = false
        var hasHitMaxBoundary: Bool = false
        var wasBelowMidpoint: Bool = false
    }

    private struct TapRecord {
        let time: TimeInterval
        let x: Float
        let y: Float
        let corner: TrackpadCorner
    }

    private struct ThreeFingerTapCandidate {
        let startTime: TimeInterval
        var touchIDs: Set<Int32>
        var startPositions: [Int32: CGPoint]
        var maxTravel: Float
        var isCancelled: Bool
    }

    private let bridge = MultitouchSupportBridge()
    private let brightnessController = BrightnessController.shared
    private let volumeController = VolumeController.shared
    private let keyboardController = KeyboardBrightnessController.shared
    private let nightShiftController = NightShiftController.shared
    private let config = GestureConfiguration.shared

    private let queue = DispatchQueue(label: "in.anshulgarg.glide.gestures", qos: .userInteractive)
    private var activeGesture: ActiveGesture?
    private var lastTapRecord: TapRecord?
    private var threeFingerCandidate: ThreeFingerTapCandidate?
    private var lastThreeFingerTapTime: TimeInterval = 0

    /// State for freezing the mouse cursor during edge sliding
    private var isCursorFrozen: Bool = false
    private var frozenCursorLocation: CGPoint? = nil

    /// Minimum movement before gesture engages (prevents accidental taps/clicks)
    private let engagementThreshold: Float = 0.020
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
            threeFingerCandidate = nil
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
        if activeGesture?.action == .nightShift {
            nightShiftController.commit()
        }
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

        let now = ProcessInfo.processInfo.systemUptime
        let physicalTouches = touches.filter { $0.state >= 2 && $0.state <= 4 }

        // MARK: - Three-Finger Tap Detection
        if config.threeFingerTapAction != .none {
            if let candidate = threeFingerCandidate {
                var updatedCandidate = candidate
                let duration = now - updatedCandidate.startTime

                // If more touches appear or duration exceeds tap window, cancel candidate
                if physicalTouches.count > 3 || duration > 0.35 {
                    updatedCandidate.isCancelled = true
                }

                // Check movement of candidate touches
                for touch in touches {
                    if updatedCandidate.touchIDs.contains(touch.identifier) {
                        if let start = updatedCandidate.startPositions[touch.identifier] {
                            let travel = hypot(touch.normalized.position.x - Float(start.x),
                                               touch.normalized.position.y - Float(start.y))
                            if travel > updatedCandidate.maxTravel {
                                updatedCandidate.maxTravel = travel
                            }
                            if travel > 0.05 {
                                updatedCandidate.isCancelled = true
                            }
                        }
                    }
                }

                // Check if all candidate touches have lifted
                let remainingCandidateTouches = physicalTouches.filter { updatedCandidate.touchIDs.contains($0.identifier) }
                if remainingCandidateTouches.isEmpty {
                    // All candidate fingers lifted within the tap window without excessive drift
                    if !updatedCandidate.isCancelled && duration >= 0.04 && duration <= 0.35 && updatedCandidate.maxTravel <= 0.05 {
                        let action = config.threeFingerTapAction
                        DispatchQueue.main.async {
                            SystemActionController.shared.execute(action)
                        }
                        if config.isHapticFeedbackEnabled {
                            bridge.performHaptic(actuationID: 6)
                        }
                        lastThreeFingerTapTime = now
                        NSLog("[Glide] Three-finger tap executed: \(action.displayName)")
                    }
                    threeFingerCandidate = nil
                } else {
                    threeFingerCandidate = updatedCandidate
                }
            } else if activeGesture == nil && physicalTouches.count == 3 && (now - lastThreeFingerTapTime > 0.40) {
                // Initialize candidate on 3 simultaneous physical touches
                var positions: [Int32: CGPoint] = [:]
                var ids = Set<Int32>()
                for t in physicalTouches {
                    ids.insert(t.identifier)
                    positions[t.identifier] = CGPoint(x: CGFloat(t.normalized.position.x), y: CGFloat(t.normalized.position.y))
                }
                threeFingerCandidate = ThreeFingerTapCandidate(
                    startTime: now,
                    touchIDs: ids,
                    startPositions: positions,
                    maxTravel: 0.0,
                    isCancelled: false
                )
            }
        } else {
            threeFingerCandidate = nil
        }

        let edgeWidth = Float(config.edgeZoneWidth)
        let edgeHeight = Float(max(config.edgeZoneWidth * 1.4, 0.05))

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
                } else if gesture.hasEngaged {
                    // Commit audio device selection on finger release
                    if gesture.action == .audioOutputSwitch, !gesture.audioDevices.isEmpty {
                        let dev = gesture.audioDevices[gesture.selectedAudioIndex]
                        AudioDeviceController.shared.setDefaultOutputDevice(id: dev.id)
                        if config.isHapticFeedbackEnabled {
                            bridge.performHaptic(actuationID: 6)
                        }
                        DispatchQueue.main.async {
                            GestureOverlayController.shared.showAudioDevice(
                                isOutput: true,
                                deviceName: dev.name,
                                icon: dev.iconName,
                                index: gesture.selectedAudioIndex + 1,
                                total: gesture.audioDevices.count,
                                isCommitted: true
                            )
                        }
                    } else if gesture.action == .audioInputSwitch, !gesture.audioDevices.isEmpty {
                        let dev = gesture.audioDevices[gesture.selectedAudioIndex]
                        AudioDeviceController.shared.setDefaultInputDevice(id: dev.id)
                        if config.isHapticFeedbackEnabled {
                            bridge.performHaptic(actuationID: 6)
                        }
                        DispatchQueue.main.async {
                            GestureOverlayController.shared.showAudioDevice(
                                isOutput: false,
                                deviceName: dev.name,
                                icon: dev.iconName,
                                index: gesture.selectedAudioIndex + 1,
                                total: gesture.audioDevices.count,
                                isCommitted: true
                            )
                        }
                    }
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
                t.normalized.position.x < (1.0 - (edgeWidth * 1.5)) &&
                t.normalized.position.y > (edgeHeight * 1.5) &&
                t.normalized.position.y < (1.0 - (edgeHeight * 1.5))
            }
            if centerTouches.count >= 2 {
                cancelGesture()
                return
            }

            let x = touch.normalized.position.x
            let y = touch.normalized.position.y

            if !gesture.hasEngaged {
                let dx = abs(x - gesture.startX)
                let dy = abs(y - gesture.startY)

                // If starting from a corner region where both horizontal and vertical edges are active,
                // dynamically resolve based on the user's initial slide direction!
                if gesture.isCornerStart {
                    let isTopActive = config.topEdgeAction != .none
                    let isBottomActive = config.bottomEdgeAction != .none
                    let isLeftActive = config.leftEdgeAction != .none
                    let isRightActive = config.rightEdgeAction != .none

                    if dx >= dy {
                        if gesture.startY >= (1.0 - edgeHeight * 1.5) && isTopActive {
                            gesture.action = config.topEdgeAction
                            gesture.isHorizontal = true
                        } else if gesture.startY <= (edgeHeight * 1.5) && isBottomActive {
                            gesture.action = config.bottomEdgeAction
                            gesture.isHorizontal = true
                        }
                    } else {
                        if gesture.startX <= (edgeWidth * 1.5) && isLeftActive {
                            gesture.action = config.leftEdgeAction
                            gesture.isHorizontal = false
                        } else if gesture.startX >= (1.0 - edgeWidth * 1.5) && isRightActive {
                            gesture.action = config.rightEdgeAction
                            gesture.isHorizontal = false
                        }
                    }
                }

                let primaryMovement = gesture.isHorizontal ? dx : dy

                // Directional inward drift rejection:
                // Cancel edge lock if finger is moving into the body of the trackpad
                let isDriftingInward: Bool
                if gesture.isHorizontal {
                    isDriftingInward = dy > (edgeHeight * 0.9) && dy > (dx * 1.2)
                } else {
                    isDriftingInward = dx > (edgeWidth * 0.9) && dx > (dy * 1.2)
                }

                if !gesture.isCornerStart && isDriftingInward {
                    cancelGesture()
                    return
                }

                if primaryMovement >= engagementThreshold {
                    gesture.hasEngaged = true
                    gesture.lastX = x
                    gesture.lastY = y
                    gesture.lastHapticValue = currentValue(for: gesture.action)

                    if gesture.action == .audioOutputSwitch {
                        let devices = AudioDeviceController.shared.outputDevices()
                        gesture.audioDevices = devices
                        if let defaultID = AudioDeviceController.shared.currentDefaultOutputDeviceID(),
                           let idx = devices.firstIndex(where: { $0.id == defaultID }) {
                            gesture.selectedAudioIndex = idx
                        } else {
                            gesture.selectedAudioIndex = 0
                        }
                        if !devices.isEmpty {
                            let dev = devices[gesture.selectedAudioIndex]
                            DispatchQueue.main.async {
                                GestureOverlayController.shared.showAudioDevice(
                                    isOutput: true,
                                    deviceName: dev.name,
                                    icon: dev.iconName,
                                    index: gesture.selectedAudioIndex + 1,
                                    total: devices.count,
                                    isCommitted: false
                                )
                            }
                        }
                    } else if gesture.action == .audioInputSwitch {
                        let devices = AudioDeviceController.shared.inputDevices()
                        gesture.audioDevices = devices
                        if let defaultID = AudioDeviceController.shared.currentDefaultInputDeviceID(),
                           let idx = devices.firstIndex(where: { $0.id == defaultID }) {
                            gesture.selectedAudioIndex = idx
                        } else {
                            gesture.selectedAudioIndex = 0
                        }
                        if !devices.isEmpty {
                            let dev = devices[gesture.selectedAudioIndex]
                            DispatchQueue.main.async {
                                GestureOverlayController.shared.showAudioDevice(
                                    isOutput: false,
                                    deviceName: dev.name,
                                    icon: dev.iconName,
                                    index: gesture.selectedAudioIndex + 1,
                                    total: devices.count,
                                    isCommitted: false
                                )
                            }
                        }
                    }

                    activeGesture = gesture

                    // Physical Force Touch click upon engagement (Actuation ID 6)
                    if config.isHapticFeedbackEnabled && gesture.action != .none {
                        bridge.performHaptic(actuationID: 6)
                    }

                    // Freeze cursor strictly upon engagement so normal pointer movement is never hijacked
                    if config.isCursorFreezeEnabled && gesture.action != .none {
                        freezeCursor()
                    }
                }
            }

            if gesture.hasEngaged && gesture.action != .none {
                let deltaPos = gesture.isHorizontal ? (x - gesture.lastX) : (y - gesture.lastY)
                gesture.lastX = x
                gesture.lastY = y

                if abs(deltaPos) > 0.0001 {
                    // Check for Fine Control: ⇧ Shift or ⌥ Option
                    let flags = CGEventSource.flagsState(.combinedSessionState)
                    let isFineControlModifier = flags.contains(.maskShift) || flags.contains(.maskAlternate)
                    let fineMultiplier: Float = (config.isFineControlEnabled && isFineControlModifier) ? 0.25 : 1.0

                    let sensitivity: Float
                    switch gesture.action {
                    case .brightness: sensitivity = Float(config.brightnessSensitivity)
                    case .volume: sensitivity = Float(config.volumeSensitivity)
                    case .keyboardBacklight: sensitivity = Float(config.keyboardSensitivity)
                    case .nightShift: sensitivity = Float(config.nightShiftSensitivity)
                    case .audioOutputSwitch, .audioInputSwitch, .none: sensitivity = 1.0
                    }

                    let delta = deltaPos * sensitivity * baseGain * fineMultiplier

                    switch gesture.action {
                    case .brightness:
                        let newBrightness = brightnessController.adjustBrightness(by: delta)
                        handleSliderHaptics(newVal: newBrightness, gesture: &gesture)
                        if config.showOverlay {
                            DispatchQueue.main.async {
                                GestureOverlayController.shared.show(type: .brightness, value: newBrightness)
                            }
                        }

                    case .volume:
                        let newVolume = volumeController.adjustVolume(by: delta)
                        let isMuted = volumeController.isMuted()
                        handleSliderHaptics(newVal: newVolume, gesture: &gesture)
                        if config.showOverlay {
                            DispatchQueue.main.async {
                                GestureOverlayController.shared.show(type: .volume, value: newVolume, isMuted: isMuted)
                            }
                        }

                    case .keyboardBacklight:
                        let newKB = keyboardController.adjustBrightness(by: delta)
                        handleSliderHaptics(newVal: newKB, gesture: &gesture)
                        if config.showOverlay {
                            DispatchQueue.main.async {
                                GestureOverlayController.shared.show(type: .keyboardBacklight, value: newKB)
                            }
                        }

                    case .nightShift:
                        let newWarmth = nightShiftController.adjustWarmth(by: delta)
                        handleSliderHaptics(newVal: newWarmth, gesture: &gesture)
                        if config.showOverlay {
                            DispatchQueue.main.async {
                                GestureOverlayController.shared.show(type: .nightShift, value: newWarmth)
                            }
                        }

                    case .audioOutputSwitch, .audioInputSwitch:
                        guard !gesture.audioDevices.isEmpty else { break }
                        gesture.audioAccumulatedDelta += deltaPos
                        let stepThreshold: Float = 0.055
                        if abs(gesture.audioAccumulatedDelta) >= stepThreshold {
                            let steps = Int(gesture.audioAccumulatedDelta / stepThreshold)
                            gesture.audioAccumulatedDelta -= Float(steps) * stepThreshold

                            let oldIndex = gesture.selectedAudioIndex
                            let newIndex = max(0, min(gesture.audioDevices.count - 1, oldIndex + steps))
                            if newIndex != oldIndex {
                                gesture.hasHitMinBoundary = false
                                gesture.hasHitMaxBoundary = false
                                gesture.selectedAudioIndex = newIndex
                                if config.isHapticFeedbackEnabled {
                                    bridge.performHaptic(actuationID: 1)
                                }
                                let dev = gesture.audioDevices[newIndex]
                                let isOut = (gesture.action == .audioOutputSwitch)
                                DispatchQueue.main.async {
                                    GestureOverlayController.shared.showAudioDevice(
                                        isOutput: isOut,
                                        deviceName: dev.name,
                                        icon: dev.iconName,
                                        index: newIndex + 1,
                                        total: gesture.audioDevices.count,
                                        isCommitted: false
                                    )
                                }
                            } else {
                                // Boundary bump when attempting to slide past the list ends
                                let isAtStart = (oldIndex == 0 && steps < 0)
                                let isAtEnd = (oldIndex == gesture.audioDevices.count - 1 && steps > 0)
                                if isAtStart && !gesture.hasHitMinBoundary {
                                    gesture.hasHitMinBoundary = true
                                    if config.isHapticFeedbackEnabled {
                                        bridge.performBoundaryHaptic()
                                    }
                                } else if isAtEnd && !gesture.hasHitMaxBoundary {
                                    gesture.hasHitMaxBoundary = true
                                    if config.isHapticFeedbackEnabled {
                                        bridge.performBoundaryHaptic()
                                    }
                                }
                            }
                        }

                    case .none:
                        break
                    }
                }

                activeGesture = gesture
            }
        } else {
            // Idle state: Check if a finger lands strictly within an active edge zone or a configured corner
            let physicalTouches = touches.filter { $0.state >= 2 && $0.state <= 4 }
            guard physicalTouches.count >= 1 && physicalTouches.count <= 2 else { return }

            let isLeftActive = config.leftEdgeAction != .none
            let isRightActive = config.rightEdgeAction != .none
            let isTopActive = config.topEdgeAction != .none
            let isBottomActive = config.bottomEdgeAction != .none

            let isEdgeTouch: (MTTouch) -> Bool = { [weak self] t in
                guard let self else { return false }
                let px = t.normalized.position.x
                let py = t.normalized.position.y

                if isLeftActive && px <= edgeWidth { return true }
                if isRightActive && px >= (1.0 - edgeWidth) { return true }
                if isTopActive && py >= (1.0 - edgeHeight) { return true }
                if isBottomActive && py <= edgeHeight { return true }

                if let c = self.cornerFor(x: px, y: py, edgeWidth: edgeWidth) {
                    return self.actionFor(corner: c) != .none
                }
                return false
            }

            guard let touch = physicalTouches.first(where: isEdgeTouch) else { return }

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

            // Determine matching rails based on touch location
            let inLeft = isLeftActive && x <= edgeWidth
            let inRight = isRightActive && x >= (1.0 - edgeWidth)
            let inTop = isTopActive && y >= (1.0 - edgeHeight)
            let inBottom = isBottomActive && y <= edgeHeight

            let detectedEdge: TrackpadEdge?
            let isHorizontal: Bool

            if inTop && !inLeft && !inRight {
                detectedEdge = .top
                isHorizontal = true
            } else if inBottom && !inLeft && !inRight {
                detectedEdge = .bottom
                isHorizontal = true
            } else if inLeft && !inTop && !inBottom {
                detectedEdge = .left
                isHorizontal = false
            } else if inRight && !inTop && !inBottom {
                detectedEdge = .right
                isHorizontal = false
            } else if inTop || inBottom {
                // In corner near top or bottom rail:
                // Check distance to horizontal rail vs vertical rail
                let distHoriz = inTop ? (1.0 - y) : y
                let distVert = (x <= 0.5) ? x : (1.0 - x)
                if distHoriz <= distVert {
                    detectedEdge = inTop ? .top : .bottom
                    isHorizontal = true
                } else {
                    detectedEdge = (x <= 0.5) ? .left : .right
                    isHorizontal = false
                }
            } else if inLeft || inRight {
                detectedEdge = inLeft ? .left : .right
                isHorizontal = false
            } else if isCornerActionConfigured {
                // Landed in a corner without an active slide rail (tap only)
                detectedEdge = nil
                isHorizontal = false
            } else {
                return
            }

            // Check Active Height Zone mode (applies ONLY to vertical side rails)
            let heightMode = config.edgeZoneHeightMode
            if !isHorizontal && !isCornerActionConfigured {
                if heightMode == 1 && y > 0.55 { return }
                if heightMode == 2 && y > 0.30 { return }
            }

            let edgeAction = detectedEdge.map { edgeActionFor(edge: $0) } ?? .none
            guard edgeAction != .none || isCornerActionConfigured else { return }

            let initialVal = currentValue(for: edgeAction)
            let now = ProcessInfo.processInfo.systemUptime

            activeGesture = ActiveGesture(
                action: edgeAction,
                isHorizontal: isHorizontal,
                touchID: touch.identifier,
                startX: x,
                startY: y,
                lastX: x,
                lastY: y,
                hasEngaged: false,
                lastHapticValue: initialVal,
                isCornerStart: isCornerActionConfigured || ((inTop || inBottom) && (inLeft || inRight)),
                initialCorner: detectedCorner,
                touchStartTime: now,
                hasHitMinBoundary: initialVal <= 0.001,
                hasHitMaxBoundary: initialVal >= 0.999,
                wasBelowMidpoint: initialVal < 0.50
            )
        }
    }

    // MARK: - Haptic Slider & Boundary Handling

    private func handleSliderHaptics(newVal: Float, gesture: inout ActiveGesture) {
        guard config.isHapticFeedbackEnabled else { return }

        // 1. Min Boundary (0% hit)
        if newVal <= 0.001 {
            if !gesture.hasHitMinBoundary {
                gesture.hasHitMinBoundary = true
                gesture.lastHapticValue = 0.0
                bridge.performBoundaryHaptic()
            }
            return
        } else {
            gesture.hasHitMinBoundary = false
        }

        // 2. Max Boundary (100% hit)
        if newVal >= 0.999 {
            if !gesture.hasHitMaxBoundary {
                gesture.hasHitMaxBoundary = true
                gesture.lastHapticValue = 1.0
                bridge.performBoundaryHaptic()
            }
            return
        } else {
            gesture.hasHitMaxBoundary = false
        }

        // 3. Midpoint Crossing (50% detent)
        let isNowBelow = newVal < 0.50
        if isNowBelow != gesture.wasBelowMidpoint {
            gesture.wasBelowMidpoint = isNowBelow
            gesture.lastHapticValue = newVal
            bridge.performMidpointHaptic()
            return
        }

        // 4. Regular incremental step tick (~3.5% delta)
        if abs(newVal - gesture.lastHapticValue) >= 0.035 {
            gesture.lastHapticValue = newVal
            bridge.performHaptic(actuationID: 1)
        }
    }

    // MARK: - Edge Helpers

    private func edgeActionFor(edge: TrackpadEdge) -> EdgeAction {
        switch edge {
        case .left: return config.leftEdgeAction
        case .right: return config.rightEdgeAction
        case .top: return config.topEdgeAction
        case .bottom: return config.bottomEdgeAction
        }
    }

    private func currentValue(for action: EdgeAction) -> Float {
        switch action {
        case .none: return 0.5
        case .brightness: return brightnessController.currentBrightness()
        case .volume: return volumeController.currentVolume()
        case .keyboardBacklight: return keyboardController.currentBrightness()
        case .nightShift: return nightShiftController.currentWarmth()
        case .audioOutputSwitch, .audioInputSwitch: return 0.0
        }
    }

    // MARK: - Corner Detection & Tap Handling

    private func cornerFor(x: Float, y: Float, edgeWidth: Float) -> TrackpadCorner? {
        let cornerW: Float = max(edgeWidth * 1.5, 0.08)
        let cornerH: Float = max(edgeWidth * 1.5, 0.09)
        let isLeft = x <= cornerW
        let isRight = x >= (1.0 - cornerW)
        let isTop = y >= (1.0 - cornerH)
        let isBottom = y <= cornerH

        if isTop && isLeft { return .topLeft }
        if isTop && isRight { return .topRight }
        if isBottom && isLeft { return .bottomLeft }
        if isBottom && isRight { return .bottomRight }
        return nil
    }

    private func actionFor(corner: TrackpadCorner) -> TapAction {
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

