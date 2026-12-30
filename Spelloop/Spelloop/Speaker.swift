import AVFoundation
import Foundation

/// Reads words aloud and plays the game sounds. Uses a recording when the app has one
/// (Speech/believe.m4a) and the phone's British voice when it does not.
@MainActor
final class Speaker {
    static let shared = Speaker()

    private let synth = AVSpeechSynthesizer()
    private var clip: AVAudioPlayer?
    private var effects: [String: AVAudioPlayer] = [:]
    var effectsOn = true

    func speak(_ word: String) {
        activate()
        clip?.stop()
        synth.stopSpeaking(at: .immediate)
        if let url = Self.clipURL(word), let player = try? AVAudioPlayer(contentsOf: url) {
            clip = player
            player.play()
            return
        }
        let line = AVSpeechUtterance(string: word)
        line.voice = Self.voice
        line.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
        line.prefersAssistiveTechnologySettings = false
        synth.speak(line)
    }

    func stop() {
        clip?.stop()
        synth.stopSpeaking(at: .immediate)
    }

    enum Effect: String { case found, miss, win, timeup }

    func play(_ effect: Effect) {
        guard effectsOn else { return }
        activate()
        if effects[effect.rawValue] == nil, let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav") {
            effects[effect.rawValue] = try? AVAudioPlayer(contentsOf: url)
        }
        effects[effect.rawValue]?.currentTime = 0
        effects[effect.rawValue]?.play()
    }

    /// Listening is part of the game, so words are heard even with the silent switch on.
    private func activate() {
        let session = AVAudioSession.sharedInstance()
        guard session.category != .playback else { return }
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    private static func clipURL(_ word: String) -> URL? {
        Bundle.main.url(forResource: WordText.key(word), withExtension: "m4a", subdirectory: "Speech")
    }

    private static let voice: AVSpeechSynthesisVoice? = {
        let british = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "en-GB" }
        return british.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: "en-GB")
    }()
}
