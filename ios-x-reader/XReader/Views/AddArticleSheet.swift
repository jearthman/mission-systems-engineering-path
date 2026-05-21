import SwiftUI

struct AddArticleSheet: View {
    enum Mode: String, CaseIterable, Identifiable {
        case link = "Link"
        case text = "Paste Text"
        var id: String { rawValue }
    }

    let onAdd: (Article) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var mode: Mode = .link
    @State private var urlString: String = ""
    @State private var pastedText: String = ""
    @State private var pastedTitle: String = ""
    @State private var isFetching = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Picker("Source", selection: $mode) {
                    ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                switch mode {
                case .link:
                    linkSection
                case .text:
                    textSection
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("Add Article")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await submit() }
                    } label: {
                        if isFetching {
                            ProgressView()
                        } else {
                            Text("Add")
                        }
                    }
                    .disabled(!canSubmit || isFetching)
                }
            }
            .onAppear(perform: prefillFromPasteboard)
        }
    }

    private var linkSection: some View {
        Section {
            TextField("https://x.com/...", text: $urlString)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        } footer: {
            Text("Posts (tweets) are fetched automatically. X Articles aren't publicly accessible — for those, switch to Paste Text.")
        }
    }

    private var textSection: some View {
        Group {
            Section("Title (optional)") {
                TextField("Title", text: $pastedTitle)
            }
            Section("Body") {
                TextEditor(text: $pastedText)
                    .frame(minHeight: 200)
            }
        }
    }

    private var canSubmit: Bool {
        switch mode {
        case .link:
            return URL(string: urlString.trimmingCharacters(in: .whitespacesAndNewlines)) != nil
        case .text:
            return !pastedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    private func prefillFromPasteboard() {
        guard urlString.isEmpty, pastedText.isEmpty else { return }
        if let str = UIPasteboard.general.string {
            let trimmed = str.trimmingCharacters(in: .whitespacesAndNewlines)
            if let url = URL(string: trimmed), url.scheme?.hasPrefix("http") == true {
                urlString = trimmed
                mode = .link
            }
        }
    }

    @MainActor
    private func submit() async {
        errorMessage = nil
        switch mode {
        case .link:
            await submitLink()
        case .text:
            submitText()
        }
    }

    private func submitLink() async {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed) else {
            errorMessage = "That's not a valid URL."
            return
        }
        isFetching = true
        defer { isFetching = false }
        do {
            let article = try await ArticleFetcher.fetch(from: url)
            onAdd(article)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func submitText() {
        let title = pastedTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = pastedText.trimmingCharacters(in: .whitespacesAndNewlines)
        let article = Article(
            sourceURL: URL(string: urlString),
            author: nil,
            title: title.isEmpty ? nil : title,
            body: body
        )
        onAdd(article)
        dismiss()
    }
}

#Preview {
    AddArticleSheet { _ in }
}
