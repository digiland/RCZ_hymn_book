//
//  ContentView.swift
//  RCZ_hymn_book
//
//  Created by Adrian Madhigi on 16/6/2025.
//

import SwiftUI

struct ContentView: View {
    @State private var library = HymnLibrary()
    @State private var userData = UserData()
    @State private var settings = UserSettings()
    @State private var router = AppRouter()

    var body: some View {
        @Bindable var router = router

        TabView(selection: $router.tab) {
            Tab("Library", systemImage: "books.vertical", value: AppTab.library) {
                LibraryView()
            }
            Tab("Favorites", systemImage: "star", value: AppTab.favorites) {
                FavoritesView()
            }
            Tab("Recent", systemImage: "clock", value: AppTab.recent) {
                RecentView()
            }
            Tab(value: AppTab.search, role: .search) {
                SearchView()
            }
        }
        .minimizingTabBarOnScroll()
        .tabAccessory(isEnabled: router.isShowingList) {
            Button {
                router.showingNumberPad = true
            } label: {
                Label("Go to \(router.book.itemName) Number", systemImage: "number")
                    .frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("numberPadAccessory")
        }
        .sheet(isPresented: $router.showingNumberPad) {
            NumberPadView()
                .presentationDetents([.height(580), .large])
        }
        .sheet(isPresented: $router.showingSettings) {
            SettingsView()
        }
        .overlay(alignment: .top) {
            if let message = router.toastMessage {
                Label(message, systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .glassCapsule()
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .environment(library)
        .environment(userData)
        .environment(settings)
        .environment(router)
        .preferredColorScheme(settings.backgroundTheme.colorScheme)
        .onAppear {
            userData.importLegacyFavorites(library.legacyFavoriteRefs)
        }
    }
}

// MARK: - Shared navigation

extension View {
    /// Every tab pushes the same reader.
    func readerDestination() -> some View {
        navigationDestination(for: ReaderRoute.self) { route in
            HymnReaderView(route: route)
        }
    }
}

#Preview {
    ContentView()
}
