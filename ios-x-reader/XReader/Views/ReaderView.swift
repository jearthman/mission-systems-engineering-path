import SwiftUI
import AVFoundation

struct ReaderView: View {
    let article: Article

    @EnvironmentObject var speech: SpeechManager
    @Environment(\.dismiss) private var dismiss
    @State private var showingVoicePicker = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header

                    HighlightedText(
                        text: article.spokenText,
                        highlight: isCurrent ? speech.spokenRange : NSRange(location: 0, length: 0)
                    )
                    .font(.body)
                    .padding(.bottom, 120)
                }
                .padding()
            }
            .safeAreaInset(edge: .bottom) {
                controlsBar
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        speech.stop()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingVoicePicker = true
                    } label: {
                        Image(systemName: "person.wave.2")
                    }
                }
            }
            .sheet(isPresented: $showingVoicePicker) {
                VoiceSettingsSheet()
            }
            .onAppear {
                if speech.currentArticleID != article.id {
                    speech.speak(article)
                }
            }
        }
    }

    private var isCurrent: Bool { speech.currentArticleID == article.id }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let author = article.author {
                Text(author).font(.subheadline).foregroundStyle(.secondary)
            }
            if let title = article.title, !title.isEmpty {
                Text(title).font(.title2).bold()
            }
            if let url = article.sourceURL {
                Link(destination: url) {
                    Text(url.absoluteString)
                        .font(.caption)
                        .foregroundStyle(.tint)
                        .lineLimit(1)
                }
            }
        }
    }

    private var controlsBar: some View {
        VStack(spacing: 12) {
            HStack(spacing: 32) {
                Button {
                    speech.skipBackward()
                } label: {
                    Image(systemName: "gobackward.15")
                        .font(.title)
                }
                .disabled(!isCurrent)

                Button {
                    if isCurrent {
                        speech.togglePlayPause()
                    } else {
                        speech.speak(article)
                    }
                } label: {
                    Image(systemName: playPauseIcon)
                        .font(.system(size: 48))
                }

                Button {
                    speech.skipForward()
                } label: {
                    Image(systemName: "goforward.15")
                        .font(.title)
                }
                .disabled(!isCurrent)
            }

            HStack {
                Image(systemName: "tortoise")
                Slider(
                    value: $speech.rate,
                    in: Double(AVSpeechUtteranceMinimumSpeechRate)...Double(AVSpeechUtteranceMaximumSpeechRate)
                )
                Image(systemName: "hare")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding()
        .background(.ultraThinMaterial)
    }

    private var playPauseIcon: String {
        if isCurrent && speech.state == .speaking { return "pause.circle.fill" }
        return "play.circle.fill"
    }
}

private struct HighlightedText: View {
    let text: String
    let highlight: NSRange

    var body: Text {
        let ns = text as NSString
        guard highlight.length > 0,
              highlight.location >= 0,
              highlight.location + highlight.length <= ns.length else {
            return Text(text)
        }
        let before = ns.substring(to: highlight.location)
        let mid = ns.substring(with: highlight)
        let after = ns.substring(from: highlight.location + highlight.length)
        return Text(before)
            + Text(mid).bold().foregroundColor(.accentColor)
            + Text(after)
    }
}

private struct VoiceSettingsSheet: View {
    @EnvironmentObject var speech: SpeechManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Voice") {
                    Picker("Voice", selection: $speech.voiceID) {
                        Text("System default").tag("")
                        ForEach(speech.availableVoices, id: \.identifier) { voice in
                            Text("\(voice.name) (\(voice.language))").tag(voice.identifier)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Pitch") {
                    Slider(value: $speech.pitch, in: 0.5...2.0)
                    Text(String(format: "%.2f×", speech.pitch))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Voice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
