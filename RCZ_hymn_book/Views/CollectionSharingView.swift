//
//  CollectionSharingView.swift
//  RCZ_hymn_book
//
//  Created by Adrian Madhigi on 19/6/2025.
//

import SwiftUI
import UIKit

/// Share a list of hymns (e.g. Favorites) as text, one PDF, or one image per hymn.
struct CollectionSharingView: View {
    let hymns: [Hymn]
    let collectionName: String
    let userSettings: UserSettings

    @State private var shareItems: [Any] = []
    @State private var showingShareSheet = false
    @State private var alert: ShareAlert?
    @State private var isGenerating = false

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 4) {
                Text(collectionName)
                    .font(.headline)
                Text(hymns.count == 1 ? "1 hymn" : "\(hymns.count) hymns")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                ShareButton(icon: "square.and.arrow.up", title: "Share All Text") {
                    share([HymnExporter.plainText(for: hymns, collectionName: collectionName)])
                }
                ShareButton(icon: "doc.richtext", title: "Export PDF", action: exportPDF)
                ShareButton(icon: "doc.on.clipboard", title: "Copy All Text") {
                    UIPasteboard.general.string = HymnExporter.plainText(for: hymns, collectionName: collectionName)
                    alert = ShareAlert(title: "Copied", message: "All hymn texts are on the clipboard.")
                }
                ShareButton(icon: "photo.stack", title: "Create Images", action: exportImages)
            }
            .padding()
            .disabled(isGenerating)

            if hymns.count > HymnExporter.maxImages {
                Text("Images are made for the first \(HymnExporter.maxImages) hymns.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if isGenerating {
                ProgressView("Generating…")
            }

            Spacer()
        }
        .sheet(isPresented: $showingShareSheet) {
            ActivityViewController(activityItems: shareItems)
        }
        .shareAlert($alert)
    }

    private func share(_ items: [Any]) {
        shareItems = items
        showingShareSheet = true
    }

    /// Runs on the main actor after a yield, so the spinner shows before the work starts.
    private func generate(_ work: @escaping @MainActor () throws -> [Any], failure: String) {
        isGenerating = true
        Task { @MainActor in
            await Task.yield()
            defer { isGenerating = false }
            do {
                share(try work())
            } catch {
                alert = ShareAlert(title: failure, message: error.localizedDescription)
            }
        }
    }

    private func exportPDF() {
        generate({
            let data = HymnExporter.pdf(for: hymns, collectionName: collectionName)
            return [try HymnExporter.writePDF(data, named: collectionName)]
        }, failure: "Couldn't Create PDF")
    }

    private func exportImages() {
        let theme = userSettings.backgroundTheme
        generate({
            try HymnExporter.imageFiles(for: hymns, theme: theme)
        }, failure: "Couldn't Create Images")
    }
}
