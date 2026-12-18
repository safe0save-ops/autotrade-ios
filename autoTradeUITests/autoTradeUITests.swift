import XCTest

final class autoTradeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testDashboardOpensEverySection() {
        let app = launchInPortrait()

        for (route, title) in [
            ("statistics", "Статистика"), ("battle", "Бои"), ("tower", "Башня"), ("sessions", "Сессии")
        ] {
            let tile = app.buttons["dashboard.\(route)"]
            XCTAssertTrue(tile.waitForExistence(timeout: 5))
            let scrollView = app.scrollViews.firstMatch
            if !scrollView.frame.contains(tile.frame) { scrollView.swipeUp() }
            XCTAssertTrue(tile.isHittable)
            tile.tap()
            let navigation = app.navigationBars[title]
            XCTAssertTrue(navigation.waitForExistence(timeout: 5))

            if route == "sessions" {
                app.buttons["sessions.9"].tap()
                XCTAssertTrue(app.navigationBars["Сессия №9"].waitForExistence(timeout: 5))
                app.navigationBars["Сессия №9"].buttons.element(boundBy: 0).tap()
            }
            navigation.buttons.element(boundBy: 0).tap()
        }
    }

    @MainActor
    func testInventoryOpensDetailAndFiltersByName() {
        let app = launchInPortrait()

        app.buttons["dashboard.inventory"].tap()
        let inventory = app.navigationBars["Инвентарь"]
        XCTAssertTrue(inventory.waitForExistence(timeout: 5))
        let firstCard = app.staticTexts["Северное сияние"]
        XCTAssertTrue(firstCard.waitForExistence(timeout: 5))
        firstCard.tap()
        let detail = app.navigationBars["Карточка"]
        XCTAssertTrue(detail.waitForExistence(timeout: 5))
        detail.buttons.element(boundBy: 0).tap()

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Orion")
        XCTAssertTrue(app.staticTexts["Карты не найдены"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSettingsCanSwitchBackToDemo() {
        let app = launchInPortrait()

        app.buttons["dashboard.settings"].tap()
        XCTAssertTrue(app.navigationBars["Подключение"].waitForExistence(timeout: 5))
        app.buttons["Сервер"].tap()
        XCTAssertTrue(app.textFields["connection.address"].waitForExistence(timeout: 5))
        app.buttons["connection.apply"].tap()
        XCTAssertTrue(app.staticTexts["Данные сервера"].waitForExistence(timeout: 5))

        app.buttons["dashboard.settings"].tap()
        app.buttons["Демо"].tap()
        app.buttons["connection.apply"].tap()
        XCTAssertTrue(app.staticTexts["Демоданные"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func launchInPortrait() -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launch()
        return app
    }
}
