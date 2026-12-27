import AVFoundation
import AppKit
import VitaBuddyCore

/// Plays tones and speaks. It stays silent during calls and on a locked screen.
@MainActor
final class SoundPlayer: NSObject {
    #if DEBUG
        /// Tests set this, so nothing is heard.
        static var simulated: ((String) -> Void)?
    #endif

    private let synthesizer = AVSpeechSynthesizer()
    /// Kept, because a sound stops when it is released.
    private var playing: NSSound?
    /// Looks for the start of a call while something is heard.
    private var callTimer: Timer?

    /// Call when a visit moves on.
    func phaseChanged(to phase: Phase, scene: BuddyScene, spoken: String, settings: SoundSettings) {
        switch phase {
        case .walkingIn:
            if let tone = settings.arrivalTone(for: scene.reminder) { play(tone, volume: settings.volume) }
        case .asking:
            // VoiceOver reads the question already.
            if settings.speaks(scene.reminder), !NSWorkspace.shared.isVoiceOverEnabled {
                speak(spoken, as: settings[scene.character], volume: settings.volume)
            }
        case .reacting(let mood):
            stop()
            if let tone = settings.answerTone(for: mood, scene.reminder) {
                play(tone, volume: settings.volume)
            }
        case .walkingOut, .hidden:
            // A tone may ring out, but nobody needs the rest of the question.
            synthesizer.stopSpeaking(at: .word)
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

    func speak(_ text: String, as voice: VoiceSettings, volume: Int) {
        guard !mustBeSilent else { return }
        #if DEBUG
            if let simulated = Self.simulated { return simulated("says \(text)") }
        #endif
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        // Nil, also for a voice that was removed, is the Mac's own choice.
        utterance.voice = voice.voice.flatMap(AVSpeechSynthesisVoice.init(identifier:))
        utterance.rate = min(
            AVSpeechUtteranceDefaultSpeechRate * Float(voice.speed) / 100,
            AVSpeechUtteranceMaximumSpeechRate
        )
        utterance.pitchMultiplier = Float(voice.pitch) / 100
        utterance.volume = Float(volume) / 100
        synthesizer.speak(utterance)
        watchForCalls()
    }

    func stop() {
        playing?.stop()
        synthesizer.stopSpeaking(at: .immediate)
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
        guard playing?.isPlaying == true || synthesizer.isSpeaking else {
            callTimer?.invalidate()
            return
        }
        Surroundings.ownSoundEnds = .now + 3
        if mustBeSilent { stop() }
    }
}

/// A voice that is installed on this Mac.
struct InstalledVoice: Identifiable, Hashable {
    let id: String
    let name: String

    /// Those that speak the user's languages or English, which the ready-made texts are in.
    @MainActor
    static func all() -> [InstalledVoice] {
        let languages = Set(
            (Locale.preferredLanguages + ["en"]).compactMap { Locale(identifier: $0).language.languageCode }
        )
        return AVSpeechSynthesisVoice.speechVoices()
            .filter { voice in
                guard let code = Locale(identifier: voice.language).language.languageCode else {
                    return false
                }
                return languages.contains(code) && !voice.voiceTraits.contains(.isNoveltyVoice)
            }
            .map { voice in
                let place = Locale.current.localizedString(forIdentifier: voice.language) ?? voice.language
                return InstalledVoice(id: voice.identifier, name: "\(voice.name), \(place)")
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
