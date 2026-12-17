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
    @State private var isSearching = false
    @FocusState private var fieldFocused: Bool

    /// Example searches shown before anything is typed; tapping one runs it.
    private let examples = ["12", "Mwari", "tendai", "Jesu"]

    var body: some View {
        @Bindable var router = router
        let results = library.search(query, in: scopeBook)
        let ids = results.map(\.id)

        NavigationStack(path: $router.searchPath) {
            List {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Section("Try") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(examples, id: \.self) { example in
                                    Button(example) { query = example }
                                        .buttonStyle(.bordered)
                                        .buttonBorderShape(.capsule)
                                }
                            }
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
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
            .searchable(text: $query, isPresented: $isSearching, prompt: "Number, title or words")
            .searchFocused($fieldFocused)
            .searchScopes($scope, activation: .onSearchPresentation) {
                Text("All").tag(SearchScope.all)
                ForEach(HymnBook.allCases) { book in
                    Text(book.title).tag(SearchScope.book(book))
                }
            }
            .readerDestination()
        }
        // Opening the Search tab goes straight to typing: field active, keyboard up.
        .onAppear(perform: startTyping)
        .onChange(of: router.tab) { _, tab in
            if tab == .search { startTyping() }
        }
    }

    private func startTyping() {
        guard router.tab == .search, router.searchPath.isEmpty else { return }
        isSearching = true
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            fieldFocused = true
        }
    }

    private var scopeBook: HymnBook? {
        if case .book(let book) = scope { book } else { nil }
    }
}
