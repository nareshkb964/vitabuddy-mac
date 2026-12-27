import AppKit
import VitaBuddyCore

/// Plays tones. It stays silent during calls and on a locked screen.
@MainActor
final class SoundPlayer: NSObject {
    #if DEBUG
        /// Tests set this, so nothing is heard.
        static var simulated: ((String) -> Void)?
    #endif

    /// Kept, because a sound stops when it is released.
    private var playing: NSSound?
    /// Looks for the start of a call while something is heard.
    private var callTimer: Timer?

    /// Call when a visit moves on.
    func phaseChanged(to phase: Phase, scene: BuddyScene, settings: SoundSettings) {
        switch phase {
        case .walkingIn:
            if let tone = settings.arrivalTone(for: scene.reminder) { play(tone, volume: settings.volume) }
        case .reacting(let mood):
            stop()
            if let tone = settings.answerTone(for: mood, scene.reminder) {
                play(tone, volume: settings.volume)
            }
        case .asking, .walkingOut, .hidden:
            break
        }
    }

    private var mustBeSilent: Bool { Surroundings.isInCall || Surroundings.isActive(.locked) }

    /// - Parameter volume: in percent.
    func play(_ tone: Tone, volume: Int) {
        guard !mustBeSilent else { return }
        #if DEBUG
            if let simulated = Self.simulated { return simulated("tone \(tone)") }
        #endif
        // A copy, so that the volume does not stick to the shared one.
        guard let sound = NSSound(named: tone.title)?.copy() as? NSSound else { return }
        playing?.stop()
        playing = sound
        sound.volume = Float(volume) / 100
        sound.play()
        watchForCalls()
    }

    func stop() {
        playing?.stop()
    }

    private func watchForCalls() {
        Surroundings.ownSoundEnds = .now + 3
        callTimer?.invalidate()
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkForCall() }
        }
        RunLoop.main.add(timer, forMode: .common)
        callTimer = timer
    }

    private func checkForCall() {
        guard playing?.isPlaying == true else {
            callTimer?.invalidate()
            return
        }
        Surroundings.ownSoundEnds = .now + 3
        if mustBeSilent { stop() }
    }
}
