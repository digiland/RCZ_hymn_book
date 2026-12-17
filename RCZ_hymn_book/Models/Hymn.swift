import Foundation

// MARK: - HymnBook

/// The four books bundled in the database. Raw values match the `type` column.
enum HymnBook: String, CaseIterable, Identifiable, Codable, Sendable {
    case hymn = "Hymn"
    case varwi = "Varwi"
    case chorus = "Chorus"
    case guide = "Guide"

    var id: String { rawValue }

    /// Plural name for lists and pickers.
    var title: String {
        switch self {
        case .hymn: "Hymns"
        case .varwi: "Varwi"
        case .chorus: "Choruses"
        case .guide: "Guide"
        }
    }

    /// Singular name used before a number, e.g. "Hymn 12".
    var itemName: String {
        switch self {
        case .hymn: "Hymn"
        case .varwi: "Varwi"
        case .chorus: "Chorus"
        case .guide: "Guide"
        }
    }

    var systemImage: String {
        switch self {
        case .hymn: "music.note.list"
        case .varwi: "music.mic"
        case .chorus: "music.quarternote.3"
        case .guide: "book.closed"
        }
    }

    var order: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

// MARK: - Verse

struct Verse: Identifiable, Hashable, Sendable {
    let number: Int
    let text: String
    var id: Int { number }
}

// MARK: - Hymn

/// One entry from the bundled book, parsed once at load time.
struct Hymn: Identifiable, Hashable, Sendable {
    /// Database row id. Only used for navigation inside one launch.
    let id: Int
    let book: HymnBook
    let number: Int
    let title: String
    /// Original title or tune reference, e.g. "Heilig Giod voor wien steeds waarheid. Gez. 11".
    let reference: String?
    let subtitle: String?
    let verses: [Verse]

    /// Folded title, reference and lyrics used for searching.
    let searchText: String
    let foldedTitle: String

    init(id: Int, book: HymnBook, number: Int, title rawTitle: String, json: String) {
        self.id = id
        self.book = book
        self.number = number

        let title = rawTitle.strippingHTML().trimmingCharacters(in: .whitespacesAndNewlines)
        self.title = title

        var reference: String?
        var subtitle: String?
        var verses: [Verse] = []

        if let data = json.data(using: .utf8),
           let raw = try? JSONDecoder().decode(RawHymn.self, from: data) {
            reference = raw.title.map { $0.strippingHTML().trimmingCharacters(in: .whitespacesAndNewlines) }
            subtitle = raw.subtitle.map { $0.strippingHTML().trimmingCharacters(in: .whitespacesAndNewlines) }
            verses = raw.data.enumerated().compactMap { index, verse in
                let text = verse.text.formatLyrics()
                return text.isEmpty ? nil : Verse(number: index + 1, text: text)
            }
        } else {
            let text = json.formatLyrics()
            if !text.isEmpty { verses = [Verse(number: 1, text: text)] }
        }

        // Drop a reference that only repeats the title.
        if let ref = reference, ref.isEmpty || Hymn.fold(ref) == Hymn.fold(title) { reference = nil }
        if let sub = subtitle, sub.isEmpty { subtitle = nil }

        self.reference = reference
        self.subtitle = subtitle
        self.verses = verses
        self.foldedTitle = Hymn.fold(title)
        self.searchText = Hymn.fold(
            ([title, reference ?? "", subtitle ?? ""] + verses.map(\.text)).joined(separator: " ")
        )
    }

    // MARK: Identity

    /// Stable key for saved user data. Survives database rebuilds, unlike `id`.
    var ref: String { Hymn.ref(book: book, number: number) }
    static func ref(book: HymnBook, number: Int) -> String { "\(book.rawValue)-\(number)" }

    static func == (lhs: Hymn, rhs: Hymn) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    // MARK: Display

    var heading: String { "\(book.itemName) \(number)" }
    var displayTitle: String { "\(number). \(title)" }
    var lyrics: String? { verses.isEmpty ? nil : verses.map(\.text).joined(separator: "\n\n") }

    var shareText: String {
        var text = "\(heading): \(title)\n\n"
        if let lyrics { text += lyrics }
        return text + "\n\nShared from RCZ Hymn Book"
    }

    /// First lyric line containing a folded search word, for search results.
    func snippet(containing word: String) -> String? {
        for verse in verses {
            for line in verse.text.split(separator: "\n") where Hymn.fold(String(line)).contains(word) {
                return line.trimmingCharacters(in: .whitespaces)
            }
        }
        return nil
    }

    // MARK: Search folding

    /// Lowercases, removes accents, apostrophes and the "....." stretch marks used in the lyrics,
    /// so "Zvokwadi muno....da" matches a search for "munoda".
    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacingOccurrences(of: "\\.{2,}", with: "", options: .regularExpression)
            .replacingOccurrences(of: "['’‘`]", with: "", options: .regularExpression)
            .replacingOccurrences(of: "(?<=\\p{L})-(?=\\p{L})", with: "", options: .regularExpression) // "tenda-i" → "tendai"
            .replacingOccurrences(of: "[^\\p{L}\\p{N}]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }
}

// MARK: - Raw JSON shape of the `data` column

private struct RawHymn: Decodable {
    let title: String?
    let subtitle: String?
    let data: [RawVerse]
}

private struct RawVerse: Decodable {
    let text: String
}

// MARK: - HTML helpers

extension String {
    /// Removes HTML tags from a string.
    func strippingHTML() -> String {
        replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
    }

    /// Turns the stored HTML lyrics into plain lines.
    func formatLyrics() -> String {
        let withBreaks = replacingOccurrences(of: "<br\\s*/?>", with: "\n", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "</p>", with: "\n\n", options: .caseInsensitive) // Guide paragraphs
        return withBreaks.strippingHTML()
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: "\n")
            .replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
