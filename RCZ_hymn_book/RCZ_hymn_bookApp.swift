//
//  RCZ_hymn_bookApp.swift
//  RCZ_hymn_book
//
//  Created by Adrian Madhigi on 16/6/2025.
//

import SwiftUI

@main
struct RCZ_hymn_bookApp: App {
    // Owned here, not per window, so two iPad windows share one copy of
    // favourites, history and settings instead of overwriting each other.
    @State private var library = HymnLibrary()
    @State private var userData = UserData()
    @State private var settings = UserSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(library)
                .environment(userData)
                .environment(settings)
                .onAppear {
                    userData.importLegacyFavorites(library.legacyFavoriteRefs)
                }
        }
    }
}
