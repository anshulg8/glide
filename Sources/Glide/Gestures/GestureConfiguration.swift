import Foundation
import SwiftUI
import ServiceManagement

/// Actions that can be assigned to edge slide gestures.
public enum EdgeAction: String, CaseIterable, Identifiable, Codable {
    case none = "none"
    case brightness = "brightness"
    case volume = "volume"
    case keyboardBacklight = "keyboard_backlight"
    case nightShift = "night_shift"
    case audioOutputSwitch = "audio_output_switch"
    case audioInputSwitch = "audio_input_switch"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: return "Off"
        case .brightness: return "Display Brightness"
        case .volume: return "Volume"
        case .keyboardBacklight: return "Keyboard Light"
        case .nightShift: return "Night Shift Warmth"
        case .audioOutputSwitch: return "Audio Output Switcher"
        case .audioInputSwitch: return "Microphone Switcher"
        }
    }

    public var iconName: String {
        switch self {
        case .none: return "slash.circle"
        case .brightness: return "sun.max.fill"
        case .volume: return "speaker.wave.3.fill"
        case .keyboardBacklight: return "keyboard.fill"
        case .nightShift: return "sun.horizon.fill"
        case .audioOutputSwitch: return "headphones"
        case .audioInputSwitch: return "mic.fill"
        }
    }
}

/// Actions triggered by discrete tap gestures (corner double-taps, three-finger tap).
public enum TapAction: String, CaseIterable, Identifiable, Codable {
    case none = "none"
    case muteMic = "mute_mic"
    case muteVolume = "mute_volume"
    case playPause = "play_pause"
    case nextTrack = "next_track"
    case previousTrack = "previous_track"
    case toggleAudioOutput = "toggle_audio_output"
    case toggleNightShift = "toggle_night_shift"
    case hideActiveApp = "hide_active_app"
    case lockScreen = "lock_screen"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: return "Off"
        case .muteMic: return "Mute Microphone"
        case .muteVolume: return "Mute Volume"
        case .playPause: return "Play / Pause Media"
        case .nextTrack: return "Next Track"
        case .previousTrack: return "Previous Track"
        case .toggleAudioOutput: return "Toggle Audio"
        case .toggleNightShift: return "Toggle Night Shift"
        case .hideActiveApp: return "Hide Frontmost App"
        case .lockScreen: return "Lock Screen"
        }
    }

    public var iconName: String {
        switch self {
        case .none: return "slash.circle"
        case .muteMic: return "mic.slash.fill"
        case .muteVolume: return "speaker.slash.fill"
        case .playPause: return "playpause.fill"
        case .nextTrack: return "forward.fill"
        case .previousTrack: return "backward.fill"
        case .toggleAudioOutput: return "headphones"
        case .toggleNightShift: return "sun.horizon.fill"
        case .hideActiveApp: return "eye.slash.fill"
        case .lockScreen: return "lock.fill"
        }
    }
}

public typealias CornerAction = TapAction
public typealias ThreeFingerTapAction = TapAction

/// Persistent user configuration for Glide trackpad gestures.
@Observable
public final class GestureConfiguration {
    public static let shared = GestureConfiguration()

    // MARK: - Keys
    public static let brightnessSensitivityKey = "glide_brightness_sensitivity"
    public static let volumeSensitivityKey = "glide_volume_sensitivity"
    public static let edgeZoneWidthKey = "glide_edge_zone_width"
    public static let showOverlayKey = "glide_show_overlay"
    public static let cursorFreezeEnabledKey = "glide_cursor_freeze_enabled"
    public static let hapticStrengthKey = "glide_haptic_strength" // 0: Off, 1: Subtle, 2: Strong
    private static let legacySwapSidesKey = "glide_swap_sides"
    public static let edgeZoneHeightModeKey = "glide_edge_zone_height_mode" // 0: Entire Edge, 1: Bottom Half, 2: Bottom Quarter
    public static let requireModifierKey = "glide_require_modifier"
    public static let fineControlEnabledKey = "glide_fine_control_enabled"
    public static let appearanceKey = "glide_appearance" // "system", "light", "dark"
    public static let autoCheckUpdatesKey = "glide_auto_check_updates"
    public static let topLeftActionKey = "glide_top_left_action"
    public static let topRightActionKey = "glide_top_right_action"
    public static let bottomLeftActionKey = "glide_bottom_left_action"
    public static let bottomRightActionKey = "glide_bottom_right_action"
    public static let leftEdgeActionKey = "glide_left_edge_action"
    public static let rightEdgeActionKey = "glide_right_edge_action"
    public static let topEdgeActionKey = "glide_top_edge_action"
    public static let bottomEdgeActionKey = "glide_bottom_edge_action"
    public static let keyboardSensitivityKey = "glide_keyboard_sensitivity"
    public static let nightShiftSensitivityKey = "glide_night_shift_sensitivity"
    public static let threeFingerTapActionKey = "glide_three_finger_tap_action"
    public static let hotkeyEnabledKey = "glide_hotkey_enabled"
    public static let hotkeyKeyCodeKey = "glide_hotkey_key_code"
    public static let hotkeyModifiersKey = "glide_hotkey_modifiers"

    // MARK: - Defaults
    public static let defaultBrightnessSensitivity: Double = 1.0
    public static let defaultVolumeSensitivity: Double = 1.0
    public static let defaultKeyboardSensitivity: Double = 1.0
    public static let defaultNightShiftSensitivity: Double = 1.0
    public static let defaultHotkeyEnabled: Bool = true
    public static let defaultHotkeyKeyCode: UInt32 = 5 // kVK_ANSI_G
    public static let defaultHotkeyModifiers: UInt32 = 4096 | 2048 // controlKey | optionKey (⌃⌥)
    public static let defaultEdgeZoneWidth: Double = 0.06 // 6% of trackpad width
    public static let defaultShowOverlay: Bool = true
    public static let defaultCursorFreezeEnabled: Bool = true
    public static let defaultHapticStrength: Int = 2 // Strong
    public static let defaultEdgeZoneHeightMode: Int = 0 // Entire Edge
    public static let defaultRequireModifier: Bool = false
    public static let defaultFineControlEnabled: Bool = true
    public static let defaultAppearance: String = "system"
    public static let defaultAutoCheckUpdates: Bool = true
    public static let defaultTopLeftAction: TapAction = .muteMic
    public static let defaultTopRightAction: TapAction = .muteVolume
    public static let defaultBottomLeftAction: TapAction = .playPause
    public static let defaultBottomRightAction: TapAction = .none
    public static let defaultThreeFingerTapAction: TapAction = .none
    public static let defaultLeftEdgeAction: EdgeAction = .brightness
    public static let defaultRightEdgeAction: EdgeAction = .volume
    public static let defaultTopEdgeAction: EdgeAction = .keyboardBacklight
    public static let defaultBottomEdgeAction: EdgeAction = .nightShift

    // MARK: - Observable Properties with UserDefaults backing

    public var brightnessSensitivity: Double {
        didSet { UserDefaults.standard.set(brightnessSensitivity, forKey: Self.brightnessSensitivityKey) }
    }

    public var volumeSensitivity: Double {
        didSet { UserDefaults.standard.set(volumeSensitivity, forKey: Self.volumeSensitivityKey) }
    }

    public var edgeZoneWidth: Double {
        didSet { UserDefaults.standard.set(edgeZoneWidth, forKey: Self.edgeZoneWidthKey) }
    }

    public var showOverlay: Bool {
        didSet { UserDefaults.standard.set(showOverlay, forKey: Self.showOverlayKey) }
    }

    public var isCursorFreezeEnabled: Bool {
        didSet { UserDefaults.standard.set(isCursorFreezeEnabled, forKey: Self.cursorFreezeEnabledKey) }
    }

    public var hapticStrength: Int {
        didSet { UserDefaults.standard.set(hapticStrength, forKey: Self.hapticStrengthKey) }
    }

    public var edgeZoneHeightMode: Int {
        didSet { UserDefaults.standard.set(edgeZoneHeightMode, forKey: Self.edgeZoneHeightModeKey) }
    }

    public var requireModifier: Bool {
        didSet { UserDefaults.standard.set(requireModifier, forKey: Self.requireModifierKey) }
    }

    public var isFineControlEnabled: Bool {
        didSet { UserDefaults.standard.set(isFineControlEnabled, forKey: Self.fineControlEnabledKey) }
    }

    public var appearanceMode: String {
        didSet {
            UserDefaults.standard.set(appearanceMode, forKey: Self.appearanceKey)
            NotificationCenter.default.post(name: Notification.Name("GlideAppearanceChanged"), object: nil)
        }
    }

    public var autoCheckUpdates: Bool {
        didSet { UserDefaults.standard.set(autoCheckUpdates, forKey: Self.autoCheckUpdatesKey) }
    }

    public var topLeftAction: TapAction {
        didSet { UserDefaults.standard.set(topLeftAction.rawValue, forKey: Self.topLeftActionKey) }
    }

    public var topRightAction: TapAction {
        didSet { UserDefaults.standard.set(topRightAction.rawValue, forKey: Self.topRightActionKey) }
    }

    public var bottomLeftAction: TapAction {
        didSet { UserDefaults.standard.set(bottomLeftAction.rawValue, forKey: Self.bottomLeftActionKey) }
    }

    public var bottomRightAction: TapAction {
        didSet { UserDefaults.standard.set(bottomRightAction.rawValue, forKey: Self.bottomRightActionKey) }
    }

    public var threeFingerTapAction: TapAction {
        didSet { UserDefaults.standard.set(threeFingerTapAction.rawValue, forKey: Self.threeFingerTapActionKey) }
    }

    public var leftEdgeAction: EdgeAction {
        didSet { UserDefaults.standard.set(leftEdgeAction.rawValue, forKey: Self.leftEdgeActionKey) }
    }

    public var rightEdgeAction: EdgeAction {
        didSet { UserDefaults.standard.set(rightEdgeAction.rawValue, forKey: Self.rightEdgeActionKey) }
    }

    public var topEdgeAction: EdgeAction {
        didSet { UserDefaults.standard.set(topEdgeAction.rawValue, forKey: Self.topEdgeActionKey) }
    }

    public var bottomEdgeAction: EdgeAction {
        didSet { UserDefaults.standard.set(bottomEdgeAction.rawValue, forKey: Self.bottomEdgeActionKey) }
    }

    public var keyboardSensitivity: Double {
        didSet { UserDefaults.standard.set(keyboardSensitivity, forKey: Self.keyboardSensitivityKey) }
    }

    public var nightShiftSensitivity: Double {
        didSet { UserDefaults.standard.set(nightShiftSensitivity, forKey: Self.nightShiftSensitivityKey) }
    }

    public var hotkey: HotkeyCombination? {
        didSet {
            if let hotkey {
                UserDefaults.standard.set(true, forKey: Self.hotkeyEnabledKey)
                UserDefaults.standard.set(Int(hotkey.keyCode), forKey: Self.hotkeyKeyCodeKey)
                UserDefaults.standard.set(Int(hotkey.carbonModifiers), forKey: Self.hotkeyModifiersKey)
            } else {
                UserDefaults.standard.set(false, forKey: Self.hotkeyEnabledKey)
            }
            GlobalHotkeyManager.shared.register(hotkey: hotkey)
        }
    }

    public var isHapticFeedbackEnabled: Bool {
        get { hapticStrength > 0 }
        set { hapticStrength = newValue ? 2 : 0 }
    }

    public var launchAtLogin: Bool {
        get {
            SMAppService.mainApp.status == .enabled
        }
        set {
            do {
                if newValue {
                    if SMAppService.mainApp.status != .enabled {
                        try SMAppService.mainApp.register()
                    }
                } else {
                    if SMAppService.mainApp.status == .enabled {
                        try SMAppService.mainApp.unregister()
                    }
                }
            } catch {
                NSLog("[Glide] Failed to toggle launch at login: \(error.localizedDescription)")
            }
        }
    }

    private init() {
        let defaults = UserDefaults.standard

        let bSens = defaults.double(forKey: Self.brightnessSensitivityKey)
        self.brightnessSensitivity = bSens > 0 ? bSens : Self.defaultBrightnessSensitivity

        let vSens = defaults.double(forKey: Self.volumeSensitivityKey)
        self.volumeSensitivity = vSens > 0 ? vSens : Self.defaultVolumeSensitivity

        let eWidth = defaults.double(forKey: Self.edgeZoneWidthKey)
        self.edgeZoneWidth = eWidth > 0 ? eWidth : Self.defaultEdgeZoneWidth

        self.showOverlay = defaults.object(forKey: Self.showOverlayKey) as? Bool ?? Self.defaultShowOverlay
        self.isCursorFreezeEnabled = defaults.object(forKey: Self.cursorFreezeEnabledKey) as? Bool ?? Self.defaultCursorFreezeEnabled
        self.hapticStrength = defaults.object(forKey: Self.hapticStrengthKey) as? Int ?? Self.defaultHapticStrength
        self.edgeZoneHeightMode = defaults.object(forKey: Self.edgeZoneHeightModeKey) as? Int ?? Self.defaultEdgeZoneHeightMode
        self.requireModifier = defaults.object(forKey: Self.requireModifierKey) as? Bool ?? Self.defaultRequireModifier
        self.isFineControlEnabled = defaults.object(forKey: Self.fineControlEnabledKey) as? Bool ?? Self.defaultFineControlEnabled
        self.appearanceMode = defaults.string(forKey: Self.appearanceKey) ?? Self.defaultAppearance
        self.autoCheckUpdates = defaults.object(forKey: Self.autoCheckUpdatesKey) as? Bool ?? Self.defaultAutoCheckUpdates

        if let raw = defaults.string(forKey: Self.topLeftActionKey), let action = TapAction(rawValue: raw) {
            self.topLeftAction = action
        } else {
            self.topLeftAction = Self.defaultTopLeftAction
        }

        if let raw = defaults.string(forKey: Self.topRightActionKey), let action = TapAction(rawValue: raw) {
            self.topRightAction = action
        } else {
            self.topRightAction = Self.defaultTopRightAction
        }

        if let raw = defaults.string(forKey: Self.bottomLeftActionKey), let action = TapAction(rawValue: raw) {
            self.bottomLeftAction = action
        } else {
            self.bottomLeftAction = Self.defaultBottomLeftAction
        }

        if let raw = defaults.string(forKey: Self.bottomRightActionKey), let action = TapAction(rawValue: raw) {
            self.bottomRightAction = action
        } else {
            self.bottomRightAction = Self.defaultBottomRightAction
        }

        if let raw = defaults.string(forKey: Self.threeFingerTapActionKey), let action = TapAction(rawValue: raw) {
            self.threeFingerTapAction = action
        } else {
            self.threeFingerTapAction = Self.defaultThreeFingerTapAction
        }

        let legacySwap = defaults.bool(forKey: Self.legacySwapSidesKey)
        if let raw = defaults.string(forKey: Self.leftEdgeActionKey), let action = EdgeAction(rawValue: raw) {
            self.leftEdgeAction = action
        } else {
            self.leftEdgeAction = legacySwap ? .volume : Self.defaultLeftEdgeAction
        }

        if let raw = defaults.string(forKey: Self.rightEdgeActionKey), let action = EdgeAction(rawValue: raw) {
            self.rightEdgeAction = action
        } else {
            self.rightEdgeAction = legacySwap ? .brightness : Self.defaultRightEdgeAction
        }

        if let raw = defaults.string(forKey: Self.topEdgeActionKey), let action = EdgeAction(rawValue: raw) {
            self.topEdgeAction = action
        } else {
            self.topEdgeAction = Self.defaultTopEdgeAction
        }

        if let raw = defaults.string(forKey: Self.bottomEdgeActionKey), let action = EdgeAction(rawValue: raw) {
            self.bottomEdgeAction = action
        } else {
            self.bottomEdgeAction = Self.defaultBottomEdgeAction
        }

        let kSens = defaults.double(forKey: Self.keyboardSensitivityKey)
        self.keyboardSensitivity = kSens > 0 ? kSens : Self.defaultKeyboardSensitivity

        let nsSens = defaults.double(forKey: Self.nightShiftSensitivityKey)
        self.nightShiftSensitivity = nsSens > 0 ? nsSens : Self.defaultNightShiftSensitivity

        let hkEnabled = defaults.object(forKey: Self.hotkeyEnabledKey) as? Bool ?? Self.defaultHotkeyEnabled
        if hkEnabled {
            let code = defaults.object(forKey: Self.hotkeyKeyCodeKey) as? Int ?? Int(Self.defaultHotkeyKeyCode)
            let mods = defaults.object(forKey: Self.hotkeyModifiersKey) as? Int ?? Int(Self.defaultHotkeyModifiers)
            self.hotkey = HotkeyCombination(keyCode: UInt32(code), carbonModifiers: UInt32(mods))
        } else {
            self.hotkey = nil
        }
    }

    public func resetToDefaults() {
        brightnessSensitivity = Self.defaultBrightnessSensitivity
        volumeSensitivity = Self.defaultVolumeSensitivity
        keyboardSensitivity = Self.defaultKeyboardSensitivity
        nightShiftSensitivity = Self.defaultNightShiftSensitivity
        edgeZoneWidth = Self.defaultEdgeZoneWidth
        showOverlay = Self.defaultShowOverlay
        isCursorFreezeEnabled = Self.defaultCursorFreezeEnabled
        hapticStrength = Self.defaultHapticStrength
        edgeZoneHeightMode = Self.defaultEdgeZoneHeightMode
        requireModifier = Self.defaultRequireModifier
        isFineControlEnabled = Self.defaultFineControlEnabled
        appearanceMode = Self.defaultAppearance
        autoCheckUpdates = Self.defaultAutoCheckUpdates
        topLeftAction = Self.defaultTopLeftAction
        topRightAction = Self.defaultTopRightAction
        bottomLeftAction = Self.defaultBottomLeftAction
        bottomRightAction = Self.defaultBottomRightAction
        threeFingerTapAction = Self.defaultThreeFingerTapAction
        leftEdgeAction = Self.defaultLeftEdgeAction
        rightEdgeAction = Self.defaultRightEdgeAction
        topEdgeAction = Self.defaultTopEdgeAction
        bottomEdgeAction = Self.defaultBottomEdgeAction
        hotkey = HotkeyCombination(keyCode: Self.defaultHotkeyKeyCode, carbonModifiers: Self.defaultHotkeyModifiers)
    }
}

