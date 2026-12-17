import SwiftUI

struct FavoritesView: View {
    @Environment(HymnLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @Environment(UserSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @State private var showingShare = false

    private var hymns: [Hymn] {
        userData.favoriteRefs
            .compactMap(library.hymn(ref:))
            .sorted { ($0.book.order, $0.number) < ($1.book.order, $1.number) }
    }

    var body: some View {
        @Bindable var router = router
        let hymns = hymns

        NavigationStack(path: $router.favoritesPath) {
            Group {
                if hymns.isEmpty {
                    ContentUnavailableView(
                        "No Favorites Yet",
                        systemImage: "star",
                        description: Text("Swipe right on a hymn, or tap the star while reading, to keep it here.")
                    )
                } else {
                    HymnList(hymns: hymns, showsBook: true)
                }
            }
            .navigationTitle("Favorites")
            .toolbar {
                if !hymns.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showingShare = true
                        } label: {
                            Label("Share Favorites", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingShare) {
                NavigationStack {
                    CollectionSharingView(hymns: hymns, collectionName: "My Favorite Hymns", userSettings: settings)
                        .navigationTitle("Share Favorites")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showingShare = false }
                            }
                        }
                }
            }
            .readerDestination()
        }
    }
}

struct RecentView: View {
    @Environment(HymnLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @Environment(AppRouter.self) private var router
    @State private var confirmingClear = false

    var body: some View {
        @Bindable var router = router
        let hymns = userData.recentRefs.compactMap(library.hymn(ref:))

        NavigationStack(path: $router.recentPath) {
            Group {
                if hymns.isEmpty {
                    ContentUnavailableView(
                        "Nothing Read Yet",
                        systemImage: "clock",
                        description: Text("Hymns you open will appear here, newest first.")
                    )
                } else {
                    HymnList(hymns: hymns, showsBook: true)
                }
            }
            .navigationTitle("Recent")
            .toolbar {
                if !hymns.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clear") { confirmingClear = true }
                    }
                }
            }
            .confirmationDialog("Clear your reading history?", isPresented: $confirmingClear, titleVisibility: .visible) {
                Button("Clear History", role: .destructive) { userData.clearRecents() }
            }
            .readerDestination()
        }
    }
}
