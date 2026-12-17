import SwiftUI

/// All four books, switched with a segmented control pinned under the title.
struct LibraryView: View {
    @Environment(HymnLibrary.self) private var library
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router

        NavigationStack(path: $router.libraryPath) {
            HymnList(hymns: library.hymns(in: router.book))
                .overlay {
                    if let error = library.loadError {
                        ContentUnavailableView("Couldn't Load Hymns", systemImage: "exclamationmark.triangle", description: Text(error))
                    }
                }
                .pinnedTopBar {
                    Picker("Book", selection: $router.book) {
                        ForEach(HymnBook.allCases) { book in
                            Text(book.title).tag(book)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
                // Inline: a large title would sit under the pinned picker's scroll-edge blur.
                .navigationTitle("RCZ Hymn Book")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            router.showingSettings = true
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            router.showingNumberPad = true
                        } label: {
                            Label("Go to Number", systemImage: "number")
                        }
                        .accessibilityIdentifier("numberPadButton")
                    }
                }
                .readerDestination()
        }
    }
}
