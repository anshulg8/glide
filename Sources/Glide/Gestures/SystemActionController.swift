import Foundation
import AppKit
import CoreAudio
import AudioToolbox

/// Manages system-level actions triggered by trackpad corner double-taps:
/// Microphone mute, media playback controls (MediaRemote), lock screen, and audio mute.
public final class SystemActionController {
    public static let shared = SystemActionController()

    // MARK: - Private Framework Dynamic Symbols

    private typealias MRMediaRemoteSendCommandFunc = @convention(c) (Int32, UnsafeMutableRawPointer?) -> Bool
    private var mrSendCommand: MRMediaRemoteSendCommandFunc?

    private typealias SACLockScreenImmediateFunc = @convention(c) () -> Void
    private var lockScreenFunc: SACLockScreenImmediateFunc?

    private init() {
        loadMediaRemote()
        loadLoginFramework()
    }

    private func loadMediaRemote() {
        guard let lib = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_LAZY) else {
            return
        }
        if let sym = dlsym(lib, "MRMediaRemoteSendCommand") {
            mrSendCommand = unsafeBitCast(sym, to: MRMediaRemoteSendCommandFunc.self)
        }
    }

    private func loadLoginFramework() {
        guard let lib = dlopen("/System/Library/PrivateFrameworks/login.framework/Versions/Current/login", RTLD_LAZY) else {
            return
        }
        if let sym = dlsym(lib, "SACLockScreenImmediate") {
            lockScreenFunc = unsafeBitCast(sym, to: SACLockScreenImmediateFunc.self)
        }
    }

    // MARK: - Action Execution

    public func execute(_ action: CornerAction) {
        switch action {
        case .none:
            break

        case .muteVolume:
            let isMuted = VolumeController.shared.toggleMute()
            let currentVol = VolumeController.shared.currentVolume()
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.show(type: .volume, value: currentVol, isMuted: isMuted)
                }
            }

        case .muteMic:
            let isMuted = toggleMicMute()
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.showMic(isMuted: isMuted)
                }
            }

        case .playPause:
            _ = mrSendCommand?(0, nil) // kMRTogglePlayPause = 0
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.showMedia(title: "Play / Pause", icon: "playpause.fill")
                }
            }

        case .nextTrack:
            _ = mrSendCommand?(4, nil) // kMRNextTrack = 4
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.showMedia(title: "Next Track", icon: "forward.fill")
                }
            }

        case .previousTrack:
            _ = mrSendCommand?(5, nil) // kMRPreviousTrack = 5
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.showMedia(title: "Previous Track", icon: "backward.fill")
                }
            }

        case .lockScreen:
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.showMedia(title: "Lock Screen", icon: "lock.fill")
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.lockScreenFunc?()
            }
        }
    }

    public func execute(_ action: ThreeFingerTapAction) {
        switch action {
        case .none:
            break

        case .muteMic:
            let isMuted = toggleMicMute()
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.showMic(isMuted: isMuted)
                }
            }

        case .playPause:
            _ = mrSendCommand?(0, nil) // kMRTogglePlayPause = 0
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.showMedia(title: "Play / Pause", icon: "playpause.fill")
                }
            }

        case .lockScreen:
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.showMedia(title: "Lock Screen", icon: "lock.fill")
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.lockScreenFunc?()
            }

        case .muteVolume:
            let isMuted = VolumeController.shared.toggleMute()
            let currentVol = VolumeController.shared.currentVolume()
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.show(type: .volume, value: currentVol, isMuted: isMuted)
                }
            }

        case .toggleAudioOutput:
            let devices = AudioDeviceController.shared.outputDevices()
            guard !devices.isEmpty else { break }
            let currentID = AudioDeviceController.shared.defaultOutputDeviceID()
            let currentIndex = devices.firstIndex(where: { $0.id == currentID }) ?? 0
            let nextIndex = (currentIndex + 1) % devices.count
            let nextDevice = devices[nextIndex]
            AudioDeviceController.shared.setDefaultOutputDevice(id: nextDevice.id)
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.showAudioDevice(
                        isOutput: true,
                        deviceName: nextDevice.name,
                        icon: nextDevice.iconName,
                        index: nextIndex + 1,
                        total: devices.count,
                        isCommitted: true
                    )
                }
            }

        case .toggleNightShift:
            let current = NightShiftController.shared.currentWarmth()
            let target: Float = current > 0.05 ? 0.0 : 0.6
            NightShiftController.shared.setWarmth(target)
            if GestureConfiguration.shared.showOverlay {
                DispatchQueue.main.async {
                    GestureOverlayController.shared.show(type: .nightShift, value: target)
                }
            }

        case .hideActiveApp:
            if let frontmost = NSWorkspace.shared.frontmostApplication {
                let appName = frontmost.localizedName ?? "App"
                frontmost.hide()
                if GestureConfiguration.shared.showOverlay {
                    DispatchQueue.main.async {
                        GestureOverlayController.shared.showMedia(title: "Hide \(appName)", icon: "eye.slash.fill")
                    }
                }
            }
        }
    }

    // MARK: - CoreAudio Microphone Management

    private func defaultInputDeviceID() -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var deviceID = kAudioObjectUnknown
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )
        guard status == noErr, deviceID != kAudioObjectUnknown else { return nil }
        return deviceID
    }

    public func isMicMuted() -> Bool {
        guard let deviceID = defaultInputDeviceID() else { return false }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var muted: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &muted)
        if status == noErr {
            return muted != 0
        }

        // Fallback: check input volume scalar
        address.mSelector = kAudioDevicePropertyVolumeScalar
        var vol: Float32 = 1.0
        size = UInt32(MemoryLayout<Float32>.size)
        let volStatus = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &vol)
        return volStatus == noErr && vol <= 0.001
    }

    public func setMicMuted(_ muted: Bool) {
        guard let deviceID = defaultInputDeviceID() else { return }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var val: UInt32 = muted ? 1 : 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectSetPropertyData(deviceID, &address, 0, nil, size, &val)

        // Fallback if mute property not supported: set volume to 0 or 1
        if status != noErr {
            address.mSelector = kAudioDevicePropertyVolumeScalar
            var vol: Float32 = muted ? 0.0 : 1.0
            _ = AudioObjectSetPropertyData(deviceID, &address, 0, nil, size, &vol)
        }
    }

    @discardableResult
    public func toggleMicMute() -> Bool {
        let newMuted = !isMicMuted()
        setMicMuted(newMuted)
        return newMuted
    }
}
