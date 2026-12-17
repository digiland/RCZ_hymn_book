//
//  ScreenshotTourTests.swift
//  App Store screenshot tour (temporary helper test).
//

import XCTest

final class ScreenshotTourTests: XCTestCase {

    private var shotDir: String {
        ProcessInfo.processInfo.environment["SHOT_DIR"] ?? "/tmp/rcz-shots"
    }

    @MainActor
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
        app.launchArguments = ["-fontSize", "20", "-lineSpacing", "6", "-lastBook", "Hymn"]
        app.launch()

        XCTAssertTrue(app.navigationBars["RCZ Hymn Book"].waitForExistence(timeout: 20))
        settle(2)
        dismissSystemAlerts(app)
        save("01-library")

        // Favorite a few hymns so the Favorites tab has content.
        let list = app.collectionViews.firstMatch
        for index in 1...3 {
            let cell = list.cells.element(boundBy: index)
            guard cell.waitForExistence(timeout: 5) else { continue }
            cell.tap()
            let favorite = app.buttons["favoriteButton"]
            if favorite.waitForExistence(timeout: 3), favorite.label == "Add to Favorites" {
                favorite.tap()
            }
            app.navigationBars.buttons.element(boundBy: 0).tap()
            settle(1)
        }

        // Jump to a number with the keypad.
        app.buttons["numberPadButton"].tap()
        XCTAssertTrue(app.buttons["1"].waitForExistence(timeout: 3))
        app.buttons["1"].tap()
        app.buttons["2"].tap()
        settle(1)
        save("02-number-pad")
        app.buttons["numberPadOpen"].tap()

        XCTAssertTrue(app.navigationBars["Hymn 12"].waitForExistence(timeout: 5))
        let favorite = app.buttons["favoriteButton"]
        if favorite.label == "Add to Favorites" { favorite.tap() }
        settle(1)
        save("03-reader")

        app.buttons["textOptionsButton"].tap()
        settle(2)
        save("04-text-options")
        app.buttons["Done"].tap()
        settle(1)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        settle(1)

        app.tabBars.buttons["Favorites"].tap()
        settle(2)
        XCTAssertTrue(app.navigationBars["Favorites"].exists)
        save("05-favorites")

        app.tabBars.buttons["Library"].tap()
        app.buttons["Settings"].tap()
        settle(2)
        save("06-settings")
        app.buttons["Done"].tap()
        settle(1)

        // Search last: while searching, iOS 26 folds the tab bar away.
        app.tabBars.buttons["Search"].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("tendai")
        settle(2)
        save("07-search")
    }
}
