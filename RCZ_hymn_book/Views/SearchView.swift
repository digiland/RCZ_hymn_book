import SwiftUI

enum SearchScope: Hashable {
    case all
    case book(HymnBook)
}

/// Searches every book at once by number, title or lyrics.
struct SearchView: View {
    @Environment(HymnLibrary.self) private var library
    @Environment(AppRouter.self) private var router
    @State private var query = ""
    @State private var scope: SearchScope = .all

    var body: some View {
        @Bindable var router = router
        let results = library.search(query, in: scopeBook)
        let ids = results.map(\.id)

        NavigationStack(path: $router.searchPath) {
            List {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Section {
                        Label("Type a number to find that hymn in every book", systemImage: "number")
                        Label("Or words from a title or any verse", systemImage: "text.magnifyingglass")
                        Label("Accents and spelling marks don't matter", systemImage: "character.cursor.ibeam")
                    }
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(results) { result in
                        NavigationLink(value: ReaderRoute(hymnID: result.hymn.id, context: ids)) {
                            HymnRow(hymn: result.hymn, snippet: result.snippet, showsBook: scope == .all)
                        }
                        .hymnRowActions(result.hymn)
                    }
                }
            }
            .listStyle(.plain)
            .overlay {
                if !query.trimmingCharacters(in: .whitespaces).isEmpty && results.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Search")
            .searchable(text: $query, prompt: "Number, title or words")
            .searchScopes($scope, activation: .onSearchPresentation) {
                Text("All").tag(SearchScope.all)
                ForEach(HymnBook.allCases) { book in
                    Text(book.title).tag(SearchScope.book(book))
                }
            }
            .readerDestination()
        }
    }

    private var scopeBook: HymnBook? {
        if case .book(let book) = scope { book } else { nil }
    }
}
