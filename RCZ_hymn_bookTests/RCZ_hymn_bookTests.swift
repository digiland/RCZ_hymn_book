//
//  RCZ_hymn_bookTests.swift
//  RCZ_hymn_bookTests
//
//  Created by Adrian Madhigi on 16/6/2025.
//

import Foundation
import PDFKit
import Testing
@testable import RCZ_hymn_book

@MainActor
struct HymnLibraryTests {
    let library = HymnLibrary()

    @Test func loadsEveryBook() {
        #expect(library.loadError == nil)
        #expect(library.all.count == 413)
        #expect(library.hymns(in: .hymn).count == 270)
        #expect(library.hymns(in: .varwi).count == 105)
        #expect(library.hymns(in: .chorus).count == 27)
        #expect(library.hymns(in: .guide).count == 11)
    }

    @Test func booksAreInNumberOrder() {
        for book in HymnBook.allCases {
            let numbers = library.hymns(in: book).map(\.number)
            #expect(numbers == numbers.sorted())
        }
    }

    @Test func parsesVersesWithoutHTML() throws {
        let hymn = try #require(library.hymn(book: .hymn, number: 12))
        #expect(hymn.title == "Kudza SHE Wedenga wako.")
        #expect(hymn.reference == "Prijs den Heer! Psalm 146.")
        #expect(hymn.verses.count > 1)
        for verse in hymn.verses {
            #expect(!verse.text.contains("<"))
        }
    }

    @Test func numberSearchFindsThatNumberFirstInEveryBook() {
        // Hymns, Varwi and Choruses have a number 12; the Guide stops at 11.
        let leading = library.search("12").prefix { $0.hymn.number == 12 }.map(\.hymn.book)
        #expect(leading == [.hymn, .varwi, .chorus])
    }

    @Test func searchIgnoresStretchMarksAndCase() {
        // Hymn 4 is written "Zvokwadi muno....da".
        let results = library.search("MUNODA", in: .hymn)
        #expect(results.contains { $0.hymn.number == 4 })
        #expect(results.first { $0.hymn.number == 4 }?.snippet?.contains("muno") == true)
    }

    @Test func searchDoesNotMatchStorageFormat() {
        // The old search scanned raw JSON and HTML, so these matched all 413 entries.
        // About 20 hymns contain real "br" words (bread, Abrahama...).
        #expect(library.search("text").count < 50)
        #expect(library.search("br").count < 50)
    }

    @Test func foldingRemovesAccentsAndMarks() {
        #expect(Hymn.fold("Zvokwadi muno....da;") == "zvokwadi munoda")
        #expect(Hymn.fold("pasi'ni") == "pasini")
        #expect(Hymn.fold("Café") == "cafe")
    }
}

@MainActor
struct UserDataTests {
    private func freshDefaults() -> UserDefaults {
        let name = "test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func favoritesPersistByStableRef() throws {
        let defaults = freshDefaults()
        let library = HymnLibrary()
        let hymn = try #require(library.hymn(book: .varwi, number: 3))

        let data = UserData(defaults: defaults)
        data.toggleFavorite(hymn)
        #expect(data.isFavorite(hymn))

        let reloaded = UserData(defaults: defaults)
        #expect(reloaded.favoriteRefs == ["Varwi-3"])

        reloaded.toggleFavorite(hymn)
        #expect(!reloaded.isFavorite(hymn))
    }

    @Test func recentsAreNewestFirstWithoutDuplicates() throws {
        let library = HymnLibrary()
        let a = try #require(library.hymn(book: .hymn, number: 1))
        let b = try #require(library.hymn(book: .hymn, number: 2))
        let data = UserData(defaults: freshDefaults())

        data.markViewed(a)
        data.markViewed(b)
        data.markViewed(a)
        #expect(data.recentRefs == ["Hymn-1", "Hymn-2"])
    }

    @Test func legacyFavoritesImportOnce() {
        let defaults = freshDefaults()
        let data = UserData(defaults: defaults)
        data.importLegacyFavorites(["Hymn-5"])
        data.toggleFavorite(HymnLibrary().hymn(ref: "Hymn-5")!)
        data.importLegacyFavorites(["Hymn-5"])
        #expect(data.favoriteRefs.isEmpty)
    }
}

@MainActor
struct ReviewFixTests {
    let library = HymnLibrary()

    @Test func bookWordPlusNumberFindsThatEntry() {
        #expect(library.search("hymn 12").first?.hymn.ref == "Hymn-12")
        #expect(library.search("Varwi 5").first?.hymn.ref == "Varwi-5")
        #expect(library.search("cho 3").first?.hymn.ref == "Chorus-3")
    }

    @Test func hyphenatedWordsFoldTogether() {
        #expect(Hymn.fold("tenda-i") == "tendai")
        #expect(Hymn.fold("Makaisvo-shananguka") == "makaisvoshananguka")
    }

    @Test func guideParagraphsKeepBlankLines() throws {
        let guide = try #require(library.hymns(in: .guide).max { ($0.lyrics?.count ?? 0) < ($1.lyrics?.count ?? 0) })
        #expect(guide.lyrics?.contains("\n\n") == true)
    }

    @Test func longEntriesSpanSeveralPDFPages() throws {
        let guide = try #require(library.hymns(in: .guide).max { ($0.lyrics?.count ?? 0) < ($1.lyrics?.count ?? 0) })
        let data = HymnExporter.pdf(for: [guide])
        let pages = try #require(PDFDocument(data: data)).pageCount
        #expect(pages > 1)
    }

    @Test func imagesGrowWithTheText() throws {
        let short = try #require(library.hymns(in: .chorus).min { ($0.lyrics?.count ?? 0) < ($1.lyrics?.count ?? 0) })
        let long = try #require(library.hymns(in: .hymn).max { ($0.lyrics?.count ?? 0) < ($1.lyrics?.count ?? 0) })
        let shortImage = HymnExporter.image(for: short, theme: .light)
        let longImage = HymnExporter.image(for: long, theme: .light)
        #expect(shortImage.scale == 1)
        #expect(longImage.size.height > shortImage.size.height * 2)
    }
}
