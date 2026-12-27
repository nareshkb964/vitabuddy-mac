import CoreAudio
import CoreGraphics
import CoreMediaIO
import Foundation
import VitaBuddyCore

/// Asks macOS whether now is a bad moment. It only reads whether a device is
/// switched on, never sound or pictures, so no permission is needed.
@MainActor
enum Surroundings {
    /// Not touching the Mac for this long counts as away.
    private static let awayAfter: TimeInterval = 5 * 60
    #if DEBUG
        /// Tests set this, so a real call on this Mac does not affect them.
        static var simulated: Set<Hold>?
    #endif

    /// Others may see the screen, and hear this Mac.
    static var isInCall: Bool { isActive(.camera) || isActive(.microphone) }

    /// The app's own sound makes a headset look busy until about then.
    static var ownSoundEnds = Date.distantPast

    static func isActive(_ hold: Hold) -> Bool {
        #if DEBUG
            if let simulated { return simulated.contains(hold) }
        #endif
        return switch hold {
        case .camera: isCameraOn
        case .microphone: isMicrophoneOn
        case .locked: isLocked
        case .away: idleTime >= awayAfter
        // `CalendarController` knows.
        case .meeting: false
        }
    }

    // MARK: - Person

    private static var isLocked: Bool {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        return session?["CGSSessionScreenIsLocked"] as? Bool ?? false
    }

    private static var idleTime: TimeInterval {
        // All bits set means any kind of event.
        guard let any = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any)
    }

    // MARK: - Microphone

    private static let system = AudioObjectID(kAudioObjectSystemObject)

    private static var isMicrophoneOn: Bool {
        audioList(system, kAudioHardwarePropertyDevices).contains { device in
            guard hasStreams(device, kAudioObjectPropertyScopeInput),
                audioFlag(device, kAudioDevicePropertyDeviceIsRunningSomewhere)
            else { return false }
            // A headset is also "running" when it only plays music.
            return !hasStreams(device, kAudioObjectPropertyScopeOutput) || isRecording(from: device)
        }
    }

    /// Whether an app is listening to this device, rather than playing through it.
    private static func isRecording(from device: AudioObjectID) -> Bool {
        // Older systems cannot tell. Then it is better to wait than to interrupt.
        guard #available(macOS 14.4, *) else { return Date.now > ownSoundEnds }
        return audioList(system, kAudioHardwarePropertyProcessObjectList).contains { process in
            audioFlag(process, kAudioProcessPropertyIsRunningInput)
                && audioList(process, kAudioProcessPropertyDevices, kAudioObjectPropertyScopeInput)
                    .contains(device)
        }
    }

    private static func hasStreams(_ device: AudioObjectID, _ scope: AudioObjectPropertyScope) -> Bool {
        var address = audioAddress(kAudioDevicePropertyStreams, scope)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(device, &address, 0, nil, &size) == noErr && size > 0
    }

    private static func audioFlag(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> Bool {
        var address = audioAddress(selector)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr && value != 0
    }

    private static func audioList(
        _ object: AudioObjectID,
        _ selector: AudioObjectPropertySelector,
        _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> [AudioObjectID] {
        var address = audioAddress(selector, scope)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(object, &address, 0, nil, &size) == noErr, size > 0 else {
            return []
        }
        let stride = MemoryLayout<AudioObjectID>.size
        var list = [AudioObjectID](repeating: 0, count: Int(size) / stride)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &list) == noErr else { return [] }
        // A device may have been unplugged between the two calls.
        return Array(list.prefix(Int(size) / stride))
    }

    private static func audioAddress(
        _ selector: AudioObjectPropertySelector,
        _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        .init(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    // MARK: - Camera

    private static var isCameraOn: Bool {
        cameras.contains { camera in
            var address = cameraAddress(kCMIODevicePropertyDeviceIsRunningSomewhere)
            var value: UInt32 = 0
            var used: UInt32 = 0
            let size = UInt32(MemoryLayout<UInt32>.size)
            return CMIOObjectGetPropertyData(camera, &address, 0, nil, size, &used, &value) == noErr
                && value != 0
        }
    }

    private static var cameras: [CMIOObjectID] {
        let system = CMIOObjectID(kCMIOObjectSystemObject)
        var address = cameraAddress(kCMIOHardwarePropertyDevices)
        var size: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else {
            return []
        }
        let stride = MemoryLayout<CMIOObjectID>.size
        var list = [CMIOObjectID](repeating: 0, count: Int(size) / stride)
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(system, &address, 0, nil, size, &used, &list) == noErr else {
            return []
        }
        return Array(list.prefix(Int(used) / stride))
    }

    private static func cameraAddress(_ selector: Int) -> CMIOObjectPropertyAddress {
        .init(
            mSelector: CMIOObjectPropertySelector(selector),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
    }
}
