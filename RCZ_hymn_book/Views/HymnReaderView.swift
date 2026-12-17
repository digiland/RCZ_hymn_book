import SwiftUI

// MARK: - Reader

/// Full-screen reading. Swipe left/right for the next hymn in the list you came from.
struct HymnReaderView: View {
    let route: ReaderRoute

    @Environment(HymnLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @Environment(UserSettings.self) private var settings
    @Environment(AppRouter.self) private var router

    @State private var currentID: Int?
    @State private var showingTextOptions = false
    @State private var showingShareOptions = false
    @State private var presenting = false

    init(route: ReaderRoute) {
        self.route = route
        _currentID = State(initialValue: route.hymnID)
    }

    private var hymns: [Hymn] { route.context.compactMap(library.hymn(id:)) }
    private var current: Hymn? { currentID.flatMap(library.hymn(id:)) }
    private var currentIndex: Int? { currentID.flatMap(route.context.firstIndex(of:)) }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(hymns) { hymn in
                    HymnPage(hymn: hymn)
                        .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $currentID)
        .scrollIndicators(.hidden)
        .background(settings.backgroundTheme.backgroundColor.ignoresSafeArea())
        .navigationTitle(current?.heading ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar { topToolbar; bottomToolbar }
        .sensoryFeedback(.selection, trigger: currentID)
        .onAppear {
            if let current { userData.markViewed(current) }
            UIApplication.shared.isIdleTimerDisabled = settings.keepScreenOn
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: currentID) {
            if let current { userData.markViewed(current) }
        }
        .onChange(of: settings.keepScreenOn) {
            UIApplication.shared.isIdleTimerDisabled = settings.keepScreenOn
        }
        .sheet(isPresented: $showingTextOptions) {
            SettingsView(showsAbout: false)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showingShareOptions) {
            if let current {
                NavigationStack {
                    SharingView(hymn: current, userSettings: settings)
                        .navigationTitle("Share")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showingShareOptions = false }
                            }
                        }
                }
                .presentationDetents([.medium])
            }
        }
        .fullScreenCover(isPresented: $presenting) {
            if let current {
                PresentationView(hymn: current, keepScreenOnAfter: settings.keepScreenOn)
            }
        }
    }

    // MARK: Toolbars

    @ToolbarContentBuilder
    private var topToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            if let current {
                let isFavorite = userData.isFavorite(current)
                Button {
                    userData.toggleFavorite(current)
                } label: {
                    Label(isFavorite ? "Remove from Favorites" : "Add to Favorites", systemImage: isFavorite ? "star.fill" : "star")
                }
                .tint(isFavorite ? .yellow : nil)
                .sensoryFeedback(.impact(weight: .light), trigger: isFavorite)
                .accessibilityIdentifier("favoriteButton")

                Menu {
                    ShareLink(item: current.shareText) {
                        Label("Share Text", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        HymnActions.copy(current, router: router)
                    } label: {
                        Label("Copy Text", systemImage: "doc.on.doc")
                    }
                    Button {
                        showingShareOptions = true
                    } label: {
                        Label("PDF or Image…", systemImage: "doc.richtext")
                    }
                } label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var bottomToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .bottomBar) {
            Button {
                step(-1)
            } label: {
                Label("Previous", systemImage: "chevron.left")
            }
            .disabled((currentIndex ?? 0) == 0)

            Spacer()

            Button {
                showingTextOptions = true
            } label: {
                Label("Text Options", systemImage: "textformat.size")
            }
            .accessibilityIdentifier("textOptionsButton")

            Button {
                presenting = true
            } label: {
                Label("Present", systemImage: "play.rectangle")
            }

            Spacer()

            Button {
                step(1)
            } label: {
                Label("Next", systemImage: "chevron.right")
            }
            .disabled((currentIndex ?? route.context.count) >= route.context.count - 1)
        }
    }

    private func step(_ offset: Int) {
        guard let index = currentIndex, route.context.indices.contains(index + offset) else { return }
        withAnimation(.snappy) { currentID = route.context[index + offset] }
    }
}

// MARK: - One page

struct HymnPage: View {
    let hymn: Hymn
    @Environment(UserSettings.self) private var settings
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    var body: some View {
        let theme = settings.backgroundTheme
        let numbered = settings.showVerseNumbers && hymn.verses.count > 1

        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(hymn.heading.uppercased())
                        .font(.caption.weight(.semibold))
                        .tracking(1.2)
                        .foregroundStyle(theme.secondaryTextColor)
                    Text(hymn.title)
                        .font(settings.titleFont(scale: scale))
                        .foregroundStyle(theme.textColor)
                        .accessibilityAddTraits(.isHeader)
                    if let reference = hymn.reference {
                        Text(reference)
                            .font(.subheadline.italic())
                            .foregroundStyle(theme.secondaryTextColor)
                    }
                    if let subtitle = hymn.subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(theme.secondaryTextColor)
                    }
                }

                if hymn.verses.isEmpty {
                    ContentUnavailableView("No Words Available", systemImage: "music.note")
                }

                ForEach(hymn.verses) { verse in
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        if numbered {
                            Text("\(verse.number)")
                                .font(settings.font(size: settings.fontSize * scale * 0.7).weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(.tint)
                                .frame(minWidth: 18 * scale, alignment: .trailing)
                                .accessibilityLabel("Verse \(verse.number)")
                        }
                        Text(verse.text)
                            .font(settings.bodyFont(scale: scale))
                            .lineSpacing(settings.lineSpacing)
                            .foregroundStyle(theme.textColor)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 40)
            .frame(maxWidth: 680, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Presentation mode

/// Big white-on-black text, one verse per page, for leading singing or showing on a TV via AirPlay.
struct PresentationView: View {
    let hymn: Hymn
    let keepScreenOnAfter: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            TabView(selection: $page) {
                ForEach(Array(hymn.verses.enumerated()), id: \.offset) { index, verse in
                    VStack(spacing: 20) {
                        Text(hymn.verses.count > 1 ? "\(hymn.heading) · Verse \(verse.number) of \(hymn.verses.count)" : hymn.heading)
                            .font(.headline)
                            .foregroundStyle(.white.opacity(0.6))
                        Text(verse.text)
                            .font(.system(size: 48, weight: .semibold, design: .serif))
                            // One lyric line per screen line: shrink to fit rather than wrap mid-line.
                            .lineLimit(verse.text.split(separator: "\n").count)
                            .minimumScaleFactor(0.2)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .padding(.horizontal, 32)
                    .padding(.vertical, 48)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            Button {
                dismiss()
            } label: {
                Label("Close", systemImage: "xmark")
                    .labelStyle(.iconOnly)
                    .font(.title3.weight(.semibold))
                    .padding(6)
            }
            .glassButtonStyle()
            .buttonBorderShape(.circle)
            .padding()
        }
        .environment(\.colorScheme, .dark)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = keepScreenOnAfter }
    }
}
