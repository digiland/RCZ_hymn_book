//
//  ScreenshotTourTests.swift
//  App Store screenshot tour (temporary helper test).
//

import XCTest

final class ScreenshotTourTests: XCTestCase {

    private var shotDir: String {
        ProcessInfo.processInfo.environment["SHOT_DIR"] ?? "/tmp/rcz-shots"
    }

    private func save(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let url = URL(fileURLWithPath: "\(shotDir)/\(name).png")
        do {
            try data.write(to: url)
            print("SAVED \(url.path)")
        } catch {
            print("SAVE FAILED \(name): \(error)")
        }
    }

    private func settle(_ s: UInt32 = 1) { sleep(s) }

    @MainActor
    private func dismissSystemAlerts(_ app: XCUIApplication) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for host in [app, springboard] {
            let alert = host.alerts.firstMatch
            if alert.exists {
                for label in ["Not Now", "Don't Allow", "Cancel", "OK", "Allow"] {
                    let b = alert.buttons[label]
                    if b.exists {
                        b.tap()
                        settle(1)
                        return
                    }
                }
            }
        }
    }

    @MainActor
    func testScreenshotTour() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-fontSize", "18", "-lineSpacing", "6"]
        app.launch()

        let navTitle = app.navigationBars["RCZ Hymn Book"]
        _ = navTitle.waitForExistence(timeout: 20)
        settle(2)
        dismissSystemAlerts(app)
        save("01-hymns-list")

        // Favorite a handful of hymns first so the Favorites tab has content
        let list = app.collectionViews.firstMatch.exists ? app.collectionViews.firstMatch : app.tables.firstMatch
        for idx in 2...6 {
            let c = list.cells.element(boundBy: idx)
            if c.waitForExistence(timeout: 5) {
                c.tap()
                settle(1)
                let fav = app.buttons["Add to favorites"]
                if fav.waitForExistence(timeout: 2) {
                    fav.tap()
                    settle(1)
                }
                let backBtn = app.navigationBars.buttons.element(boundBy: 0)
                if backBtn.waitForExistence(timeout: 2) {
                    backBtn.tap()
                    settle(1)
                }
            }
        }

        // Open the second hymn in the list
        let cell = list.cells.element(boundBy: 1)
        if cell.waitForExistence(timeout: 8) {
            cell.tap()
        }
        settle(2)
        dismissSystemAlerts(app)

        // Mark favorite from detail view so the star is filled in the shot
        let addFav = app.buttons["Add to favorites"]
        if addFav.waitForExistence(timeout: 3) {
            addFav.tap()
            settle(1)
        }
        save("02-hymn-detail")

        // Reading settings sheet from detail view
        let reading = app.buttons["Reading settings"]
        if reading.waitForExistence(timeout: 3) {
            reading.tap()
            settle(2)
            save("03-reading-settings")
            let done = app.buttons["Done"]
            if done.waitForExistence(timeout: 3) {
                done.tap()
                settle(1)
            }
        }

        // Back to list
        let back = app.navigationBars.buttons.element(boundBy: 0)
        if back.waitForExistence(timeout: 3) {
            back.tap()
            settle(1)
        }

        // Search
        let search = app.textFields["Search hymns"]
        if search.waitForExistence(timeout: 3) {
            search.tap()
            settle(1)
            dismissSystemAlerts(app)
            search.typeText("tendai\n")
            settle(2)
            dismissSystemAlerts(app)
            save("04-search")
            let clear = app.buttons["Clear search text"]
            if clear.waitForExistence(timeout: 2) {
                clear.tap()
                settle(1)
            }
        }

        let tabBar = app.tabBars.firstMatch
        func openTab(_ name: String) {
            let direct = tabBar.buttons[name].firstMatch
            if direct.exists {
                direct.tap()
                return
            }
            let tabBarItem = app.tabBars.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch
            if tabBarItem.exists {
                tabBarItem.tap()
                return
            }
            let more = tabBar.buttons["More"].firstMatch
            if more.exists {
                more.tap()
                settle(1)
                let menuItem = app.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch
                if menuItem.waitForExistence(timeout: 2) {
                    menuItem.tap()
                } else {
                    let st = app.staticTexts[name].firstMatch
                    if st.exists { st.tap() }
                }
                return
            }
            let anyButton = app.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch
            if anyButton.exists {
                anyButton.tap()
            }
        }

        openTab("Favorites")
        settle(2)
        save("05-favorites")

        openTab("Settings")
        settle(2)
        save("06-settings")

        openTab("Guide")
        settle(2)
        save("07-guide")
    }
}
