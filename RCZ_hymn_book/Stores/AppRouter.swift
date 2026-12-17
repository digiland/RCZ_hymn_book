import SwiftUI
import Observation

enum AppTab: Hashable {
    case library, favorites, recent, search
}

/// Opens the reader on one hymn, able to swipe through `context` (hymn ids in order).
struct ReaderRoute: Hashable {
    let hymnID: Int
    let context: [Int]
}

/// App-wide navigation state, so any screen (or the number pad) can open a hymn.
@MainActor
@Observable
final class AppRouter {
    var tab: AppTab = .library
    var book: HymnBook {
        didSet { UserDefaults.standard.set(book.rawValue, forKey: "lastBook") }
    }

    var libraryPath: [ReaderRoute] = []
    var favoritesPath: [ReaderRoute] = []
    var recentPath: [ReaderRoute] = []
    var searchPath: [ReaderRoute] = []

    var showingNumberPad = false
    var showingSettings = false

    private(set) var toastMessage: String?
    @ObservationIgnored private var toastTask: Task<Void, Never>?

    init() {
        book = UserDefaults.standard.string(forKey: "lastBook").flatMap(HymnBook.init(rawValue:)) ?? .hymn
    }

    /// True when the current tab shows its list rather than a pushed reader.
    var isShowingList: Bool {
        switch tab {
        case .library: libraryPath.isEmpty
        case .favorites: favoritesPath.isEmpty
        case .recent: recentPath.isEmpty
        case .search: false // the search field already sits in that spot
        }
    }

    /// Jumps to the Library tab and opens the hymn, swipeable through its whole book.
    func open(_ hymn: Hymn, in library: HymnLibrary) {
        tab = .library
        book = hymn.book
        libraryPath = [ReaderRoute(hymnID: hymn.id, context: library.hymns(in: hymn.book).map(\.id))]
    }

    func showToast(_ message: String) {
        withAnimation(.snappy) { toastMessage = message }
        AccessibilityNotification.Announcement(message).post()
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            withAnimation(.snappy) { toastMessage = nil }
        }
    }
}
