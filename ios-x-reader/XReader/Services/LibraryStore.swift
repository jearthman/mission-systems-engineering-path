import Foundation
import SwiftUI

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var articles: [Article] = []

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.fileURL = dir.appendingPathComponent("library.json")
        load()
    }

    func add(_ article: Article) {
        articles.insert(article, at: 0)
        save()
    }

    func remove(at offsets: IndexSet) {
        articles.remove(atOffsets: offsets)
        save()
    }

    func remove(id: UUID) {
        articles.removeAll { $0.id == id }
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let decoded = try? JSONDecoder().decode([Article].self, from: data) {
            articles = decoded
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(articles)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            print("LibraryStore save failed: \(error)")
        }
    }
}
