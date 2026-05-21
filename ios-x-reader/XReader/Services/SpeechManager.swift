import AVFoundation
import Combine
import SwiftUI

@MainActor
final class SpeechManager: NSObject, ObservableObject {
    enum State: Equatable {
        case idle
        case speaking
        case paused
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var currentArticleID: UUID?
    @Published private(set) var spokenRange: NSRange = NSRange(location: 0, length: 0)
    @Published private(set) var fullText: String = ""

    @AppStorage("speech.rate") var rate: Double = Double(AVSpeechUtteranceDefaultSpeechRate)
    @AppStorage("speech.pitch") var pitch: Double = 1.0
    @AppStorage("speech.voiceID") var voiceID: String = ""

    private let synth = AVSpeechSynthesizer()

    override init() {
        super.init()
        synth.delegate = self
    }

    var availableVoices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
            .sorted { $0.name < $1.name }
    }

    func speak(_ article: Article) {
        let text = article.spokenText
        fullText = text
        currentArticleID = article.id
        spokenRange = NSRange(location: 0, length: 0)

        synth.stopSpeaking(at: .immediate)

        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = Float(rate)
        utterance.pitchMultiplier = Float(pitch)
        if let voice = resolvedVoice() {
            utterance.voice = voice
        }
        synth.speak(utterance)
        state = .speaking
    }

    func togglePlayPause() {
        switch state {
        case .speaking:
            synth.pauseSpeaking(at: .word)
            state = .paused
        case .paused:
            synth.continueSpeaking()
            state = .speaking
        case .idle:
            break
        }
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
        state = .idle
        currentArticleID = nil
        spokenRange = NSRange(location: 0, length: 0)
    }

    func skipForward(seconds: TimeInterval = 15) {
        // AVSpeechSynthesizer doesn't support seeking; approximate by
        // jumping to a later word boundary in the source text.
        seekRelative(words: Int(seconds * 2))
    }

    func skipBackward(seconds: TimeInterval = 15) {
        seekRelative(words: -Int(seconds * 2))
    }

    private func seekRelative(words: Int) {
        guard !fullText.isEmpty, currentArticleID != nil else { return }
        let nsText = fullText as NSString
        var location = spokenRange.location + spokenRange.length
        if words < 0 {
            for _ in 0..<(-words) {
                location = previousWordBoundary(in: nsText, from: location)
                if location == 0 { break }
            }
        } else {
            for _ in 0..<words {
                location = nextWordBoundary(in: nsText, from: location)
                if location >= nsText.length { break }
            }
        }
        let remaining = nsText.substring(from: min(location, nsText.length))
        guard !remaining.isEmpty else { stop(); return }

        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: remaining)
        utterance.rate = Float(rate)
        utterance.pitchMultiplier = Float(pitch)
        if let voice = resolvedVoice() { utterance.voice = voice }
        spokenRange = NSRange(location: location, length: 0)
        synth.speak(utterance)
        state = .speaking
    }

    private func nextWordBoundary(in text: NSString, from loc: Int) -> Int {
        var i = max(0, min(loc, text.length))
        while i < text.length, !isWhitespace(text.character(at: i)) { i += 1 }
        while i < text.length, isWhitespace(text.character(at: i)) { i += 1 }
        return i
    }

    private func previousWordBoundary(in text: NSString, from loc: Int) -> Int {
        var i = max(0, min(loc, text.length)) - 1
        while i > 0, isWhitespace(text.character(at: i)) { i -= 1 }
        while i > 0, !isWhitespace(text.character(at: i - 1)) { i -= 1 }
        return max(i, 0)
    }

    private func isWhitespace(_ ch: unichar) -> Bool {
        guard let scalar = Unicode.Scalar(ch) else { return false }
        return CharacterSet.whitespacesAndNewlines.contains(scalar)
    }

    private func resolvedVoice() -> AVSpeechSynthesisVoice? {
        if !voiceID.isEmpty, let v = AVSpeechSynthesisVoice(identifier: voiceID) {
            return v
        }
        return AVSpeechSynthesisVoice(language: "en-US")
    }
}

extension SpeechManager: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.state = .idle
            self.currentArticleID = nil
            self.spokenRange = NSRange(location: 0, length: 0)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            if self.state != .speaking {
                self.state = .idle
            }
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        willSpeakRangeOfSpeechString characterRange: NSRange,
        utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in
            // The utterance's text may be a suffix of fullText (after a seek),
            // so offset the range into fullText coordinates.
            let offset = (self.fullText as NSString).length - (utterance.speechString as NSString).length
            self.spokenRange = NSRange(
                location: max(0, characterRange.location + offset),
                length: characterRange.length
            )
        }
    }
}

