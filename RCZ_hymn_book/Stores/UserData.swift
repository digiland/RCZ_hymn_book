import Foundation
import Observation

/// Favourites and history, saved on the device (never in the read-only bundled database).
@MainActor
@Observable
final class UserData {
    /// Hymn refs ("Hymn-12"), most recently added first.
    private(set) var favoriteRefs: [String]
    /// Hymn refs, most recently opened first.
    private(set) var recentRefs: [String]

    @ObservationIgnored private let defaults: UserDefaults
    private static let favoritesKey = "favoriteHymns"
    private static let recentsKey = "recentHymns"
    private static let legacyImportKey = "didImportLegacyFavorites"
    static let recentLimit = 50

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        favoriteRefs = defaults.stringArray(forKey: Self.favoritesKey) ?? []
        recentRefs = defaults.stringArray(forKey: Self.recentsKey) ?? []
    }

    // MARK: - Favourites

    func isFavorite(_ hymn: Hymn) -> Bool { favoriteRefs.contains(hymn.ref) }

    func toggleFavorite(_ hymn: Hymn) {
        setFavorite(!isFavorite(hymn), for: hymn)
    }

    func setFavorite(_ favorite: Bool, for hymn: Hymn) {
        favoriteRefs.removeAll { $0 == hymn.ref }
        if favorite { favoriteRefs.insert(hymn.ref, at: 0) }
        defaults.set(favoriteRefs, forKey: Self.favoritesKey)
    }

    /// One-time import of favourites that older builds wrote into the bundled database.
    func importLegacyFavorites(_ refs: [String]) {
        guard !defaults.bool(forKey: Self.legacyImportKey) else { return }
        defaults.set(true, forKey: Self.legacyImportKey)
        let new = refs.filter { !favoriteRefs.contains($0) }
        guard !new.isEmpty else { return }
        favoriteRefs.append(contentsOf: new)
        defaults.set(favoriteRefs, forKey: Self.favoritesKey)
    }

    // MARK: - Recents

    func markViewed(_ hymn: Hymn) {
        guard recentRefs.first != hymn.ref else { return }
        recentRefs.removeAll { $0 == hymn.ref }
        recentRefs.insert(hymn.ref, at: 0)
        if recentRefs.count > Self.recentLimit { recentRefs.removeLast(recentRefs.count - Self.recentLimit) }
        defaults.set(recentRefs, forKey: Self.recentsKey)
    }

    func clearRecents() {
        recentRefs = []
        defaults.set(recentRefs, forKey: Self.recentsKey)
    }
}
