//
//  HymnRow.swift
//  RCZ_hymn_book
//

import SwiftUI

// MARK: - Row

struct HymnRow: View {
    let hymn: Hymn
    var snippet: String? = nil
    var showsBook = false

    @Environment(UserData.self) private var userData
    @ScaledMetric(relativeTo: .headline) private var badgeSize: CGFloat = 44

    var body: some View {
        HStack(spacing: 14) {
            Text("\(hymn.number)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.tint)
                .minimumScaleFactor(0.7)
                .frame(width: badgeSize, height: badgeSize)
                .background(.tint.opacity(0.12), in: .rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 2) {
                Text(hymn.title)
                    .font(.body.weight(.semibold))
                    .lineLimit(2)
                if let secondary {
                    Text(secondary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            if userData.isFavorite(hymn) {
                Image(systemName: "star.fill")
                    .foregroundStyle(.yellow)
                    .imageScale(.small)
                    .accessibilityLabel("Favorite")
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        var parts = ["\(hymn.heading), \(hymn.title)"]
        if let snippet { parts.append(snippet) }
        if userData.isFavorite(hymn) { parts.append("Favorite") }
        return parts.joined(separator: ", ")
    }

    private var secondary: String? {
        switch (showsBook, snippet) {
        case (true, let snippet?): "\(hymn.book.itemName) · \(snippet)"
        case (true, nil): hymn.book.itemName
        case (false, let snippet): snippet
        }
    }
}

// MARK: - Row actions (swipe + long press)

struct HymnRowActions: ViewModifier {
    let hymn: Hymn
    @Environment(UserData.self) private var userData
    @Environment(AppRouter.self) private var router

    func body(content: Content) -> some View {
        let isFavorite = userData.isFavorite(hymn)
        content
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                Button {
                    userData.toggleFavorite(hymn)
                } label: {
                    Label(isFavorite ? "Unfavorite" : "Favorite", systemImage: isFavorite ? "star.slash" : "star.fill")
                }
                .tint(.yellow)
            }
            .swipeActions(edge: .trailing) {
                Button {
                    HymnActions.copy(hymn, router: router)
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }
                .tint(.blue)
            }
            .contextMenu {
                Button {
                    userData.toggleFavorite(hymn)
                } label: {
                    Label(isFavorite ? "Remove from Favorites" : "Add to Favorites", systemImage: isFavorite ? "star.slash" : "star")
                }
                Button {
                    HymnActions.copy(hymn, router: router)
                } label: {
                    Label("Copy Text", systemImage: "doc.on.doc")
                }
                ShareLink(item: hymn.shareText) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
            }
    }
}

extension View {
    func hymnRowActions(_ hymn: Hymn) -> some View {
        modifier(HymnRowActions(hymn: hymn))
    }
}

@MainActor
enum HymnActions {
    static func copy(_ hymn: Hymn, router: AppRouter) {
        UIPasteboard.general.string = hymn.shareText
        router.showToast("Copied \(hymn.heading)")
    }
}

// MARK: - A list of hymns that opens the reader

/// Shared by Favorites, Recent and Library: each row pushes the reader with the whole list as context.
struct HymnList: View {
    let hymns: [Hymn]
    var showsBook = false

    var body: some View {
        let ids = hymns.map(\.id)
        List(hymns) { hymn in
            NavigationLink(value: ReaderRoute(hymnID: hymn.id, context: ids)) {
                HymnRow(hymn: hymn, showsBook: showsBook)
            }
            .hymnRowActions(hymn)
        }
        .listStyle(.plain)
    }
}
