import SwiftUI

struct ContentView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var speech: SpeechManager
    @State private var showingAdd = false
    @State private var selected: Article?

    var body: some View {
        NavigationStack {
            LibraryView(selected: $selected)
                .navigationTitle("X Reader")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showingAdd = true
                        } label: {
                            Label("Add", systemImage: "plus")
                        }
                    }
                }
                .sheet(isPresented: $showingAdd) {
                    AddArticleSheet { article in
                        library.add(article)
                        selected = article
                    }
                }
                .sheet(item: $selected) { article in
                    ReaderView(article: article)
                }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(LibraryStore())
        .environmentObject(SpeechManager())
}
