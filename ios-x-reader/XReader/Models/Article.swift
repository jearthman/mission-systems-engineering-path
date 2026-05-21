import Foundation

struct Article: Identifiable, Codable, Hashable {
    var id: UUID
    var sourceURL: URL?
    var author: String?
    var title: String?
    var body: String
    var addedAt: Date

    init(
        id: UUID = UUID(),
        sourceURL: URL? = nil,
        author: String? = nil,
        title: String? = nil,
        body: String,
        addedAt: Date = Date()
    ) {
        self.id = id
        self.sourceURL = sourceURL
        self.author = author
        self.title = title
        self.body = body
        self.addedAt = addedAt
    }

    var displayTitle: String {
        if let t = title, !t.isEmpty { return t }
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.prefix(60))
    }

    var spokenText: String {
        var pieces: [String] = []
        if let author, !author.isEmpty { pieces.append("From \(author).") }
        if let title, !title.isEmpty { pieces.append(title) }
        pieces.append(body)
        return pieces.joined(separator: "\n\n")
    }
}
