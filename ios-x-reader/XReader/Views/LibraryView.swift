import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var library: LibraryStore
    @Binding var selected: Article?

    var body: some View {
        Group {
            if library.articles.isEmpty {
                EmptyLibraryView()
            } else {
                List {
                    ForEach(library.articles) { article in
                        Button {
                            selected = article
                        } label: {
                            ArticleRow(article: article)
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { library.remove(at: $0) }
                }
                .listStyle(.plain)
            }
        }
    }
}

private struct ArticleRow: View {
    let article: Article

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(article.displayTitle)
                .font(.headline)
                .lineLimit(2)
            if let author = article.author {
                Text(author)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text(article.addedAt, style: .relative)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}

private struct EmptyLibraryView: View {
    var body: some View {
        ContentUnavailableView {
            Label("No articles yet", systemImage: "text.bubble")
        } description: {
            Text("Tap + to paste an X link or article text.")
        }
    }
}
