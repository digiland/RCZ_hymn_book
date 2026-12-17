//
//  SharingView.swift
//  RCZ_hymn_book
//
//  Created by Adrian Madhigi on 19/6/2025.
//

import SwiftUI
import UIKit

// MARK: - SharingView

/// Share one hymn as text, PDF or image.
struct SharingView: View {
    let hymn: Hymn
    let userSettings: UserSettings

    @State private var shareItems: [Any] = []
    @State private var showingShareSheet = false
    @State private var alert: ShareAlert?

    var body: some View {
        VStack(spacing: 20) {
            Text(hymn.displayTitle)
                .font(.headline)
                .multilineTextAlignment(.center)
                .padding(.top)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                ShareButton(icon: "square.and.arrow.up", title: "Share Text") {
                    share([hymn.shareText])
                }
                ShareButton(icon: "doc.richtext", title: "Export PDF", action: exportPDF)
                ShareButton(icon: "doc.on.clipboard", title: "Copy Text") {
                    UIPasteboard.general.string = hymn.shareText
                    alert = ShareAlert(title: "Copied", message: "The hymn text is on the clipboard.")
                }
                ShareButton(icon: "photo", title: "Create Image") {
                    share([HymnExporter.image(for: hymn, theme: userSettings.backgroundTheme)])
                }
            }
            .padding()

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

    private func exportPDF() {
        do {
            let data = HymnExporter.pdf(for: [hymn])
            share([try HymnExporter.writePDF(data, named: "\(hymn.heading) \(hymn.title)")])
        } catch {
            alert = ShareAlert(title: "Couldn't Create PDF", message: error.localizedDescription)
        }
    }
}

// MARK: - Alert

struct ShareAlert: Identifiable {
    let title: String
    let message: String
    var id: String { title + message }
}

extension View {
    func shareAlert(_ alert: Binding<ShareAlert?>) -> some View {
        self.alert(alert.wrappedValue?.title ?? "", isPresented: Binding(
            get: { alert.wrappedValue != nil },
            set: { if !$0 { alert.wrappedValue = nil } }
        )) {
            Button("OK") {}
        } message: {
            Text(alert.wrappedValue?.message ?? "")
        }
    }
}

// MARK: - ShareButton

struct ShareButton: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.caption)
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 72)
            .padding(.vertical, 4)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

// MARK: - ActivityViewController

struct ActivityViewController: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
