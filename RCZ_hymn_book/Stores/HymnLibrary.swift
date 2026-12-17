import Foundation
import Observation
import SQLite3

/// The bundled hymn content. Read-only: user data lives in `UserData`.
@MainActor
@Observable
final class HymnLibrary {
    private(set) var all: [Hymn] = []
    private(set) var loadError: String?

    @ObservationIgnored private var byID: [Int: Hymn] = [:]
    @ObservationIgnored private var byRef: [String: Hymn] = [:]
    @ObservationIgnored private var byBook: [HymnBook: [Hymn]] = [:]

    /// Favourites saved by older builds into the bundled database (simulator only in practice).
    @ObservationIgnored private(set) var legacyFavoriteRefs: [String] = []

    init(databaseURL: URL? = Bundle.main.url(forResource: "rcz", withExtension: "db")) {
        guard let databaseURL else {
            loadError = "The hymn database is missing from the app."
            return
        }
        load(from: databaseURL)
    }

    // MARK: - Lookup

    func hymns(in book: HymnBook) -> [Hymn] { byBook[book] ?? [] }
    func hymn(id: Int) -> Hymn? { byID[id] }
    func hymn(ref: String) -> Hymn? { byRef[ref] }
    func hymn(book: HymnBook, number: Int) -> Hymn? { byRef[Hymn.ref(book: book, number: number)] }

    func numberRange(in book: HymnBook) -> ClosedRange<Int>? {
        let hymns = hymns(in: book)
        guard let first = hymns.first, let last = hymns.last else { return nil }
        return first.number...last.number
    }

    // MARK: - Search

    struct SearchResult: Identifiable {
        let hymn: Hymn
        let snippet: String?
        var id: Int { hymn.id }
    }

    /// Ranks number matches first, then title starts, title words, then lyrics.
    func search(_ query: String, in book: HymnBook? = nil) -> [SearchResult] {
        let folded = Hymn.fold(query)
        guard !folded.isEmpty else { return [] }
        let words = folded.split(separator: " ").map(String.init)
        let number = Int(folded)
        let bookNumber = Self.bookAndNumber(words)

        var ranked: [(rank: Int, result: SearchResult)] = []
        for hymn in all where book == nil || hymn.book == book {
            let rank: Int
            if let bookNumber, hymn.book == bookNumber.book, hymn.number == bookNumber.number {
                rank = 0
            } else if let number, hymn.number == number {
                rank = 0
            } else if hymn.foldedTitle.hasPrefix(folded) {
                rank = 1
            } else if words.allSatisfy(hymn.foldedTitle.contains) {
                rank = 2
            } else if words.allSatisfy(hymn.searchText.contains) {
                rank = 3
            } else {
                continue
            }
            let snippet = rank == 3 ? hymn.snippet(containing: words[0]) : nil
            ranked.append((rank, SearchResult(hymn: hymn, snippet: snippet)))
        }

        return ranked.sorted {
            if $0.rank != $1.rank { return $0.rank < $1.rank }
            if $0.result.hymn.book != $1.result.hymn.book { return $0.result.hymn.book.order < $1.result.hymn.book.order }
            return $0.result.hymn.number < $1.result.hymn.number
        }.map(\.result)
    }

    /// Reads queries like "hymn 12", "varwi 5" or "cho 3" as a book plus a number.
    private static func bookAndNumber(_ words: [String]) -> (book: HymnBook, number: Int)? {
        guard words.count == 2, words[0].count >= 3, let number = Int(words[1]) else { return nil }
        let word = words[0]
        let book = HymnBook.allCases.first { book in
            [book.itemName, book.title].map(Hymn.fold).contains { $0.hasPrefix(word) }
        }
        return book.map { ($0, number) }
    }

    // MARK: - Loading

    private func load(from url: URL) {
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            loadError = "Unable to open the hymn database."
            sqlite3_close(db)
            return
        }
        defer { sqlite3_close(db) }

        var statement: OpaquePointer?
        let sql = "SELECT _id, type, key, title, data, favorite FROM data"
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            loadError = "Unable to read the hymn database: \(String(cString: sqlite3_errmsg(db)))"
            return
        }
        defer { sqlite3_finalize(statement) }

        func text(_ column: Int32) -> String {
            sqlite3_column_text(statement, column).map { String(cString: $0) } ?? ""
        }

        var loaded: [Hymn] = []
        var legacy: [String] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let type = text(1).trimmingCharacters(in: .whitespacesAndNewlines)
            guard let book = HymnBook.allCases.first(where: { $0.rawValue.caseInsensitiveCompare(type) == .orderedSame }) else {
                continue
            }
            let hymn = Hymn(
                id: Int(sqlite3_column_int(statement, 0)),
                book: book,
                number: Int(sqlite3_column_int(statement, 2)),
                title: text(3),
                json: text(4)
            )
            loaded.append(hymn)
            if sqlite3_column_int(statement, 5) != 0 { legacy.append(hymn.ref) }
        }

        loaded.sort { ($0.book.order, $0.number) < ($1.book.order, $1.number) }
        all = loaded
        legacyFavoriteRefs = legacy
        byID = Dictionary(loaded.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        byRef = Dictionary(loaded.map { ($0.ref, $0) }, uniquingKeysWith: { first, _ in first })
        byBook = Dictionary(grouping: loaded, by: \.book)

        if loaded.isEmpty { loadError = "No hymns were found in the database." }
    }
}
