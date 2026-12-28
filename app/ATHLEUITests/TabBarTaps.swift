import XCTest

/// The floating tab bar lies over the page, and XCTest calls a row "hittable" even when its middle is behind the bar: the tap
/// then changes the tab instead of opening the row (run 52087242263: the Workout row "opened" Campus).
/// A person sees the bar and scrolls first, so these taps do the same.
extension XCTestCase {
    /// Where the bar starts, or nil while a sheet covers it.
    func tabBarTop(_ app: XCUIApplication) -> CGFloat? {
        let item = app.buttons["tab.today"].firstMatch
        return item.exists ? item.frame.minY - 6 : nil
    }

    func isClearOfTabBar(_ element: XCUIElement, _ app: XCUIApplication) -> Bool {
        guard let top = tabBarTop(app) else { return true }
        return element.frame.maxY <= top
    }

    /// Scrolls slowly until all of it stands above the bar.
    func bringAboveTabBar(_ element: XCUIElement, _ app: XCUIApplication) {
        for _ in 0..<12 where !(element.exists && element.isHittable && isClearOfTabBar(element, app)) {
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)))
        }
    }

    func tapAboveTabBar(_ element: XCUIElement, _ app: XCUIApplication, line: UInt = #line, file: StaticString = #filePath) {
        bringAboveTabBar(element, app)
        XCTAssertTrue(isClearOfTabBar(element, app), "it stays behind the tab bar, so nobody could tap it", file: file, line: line)
        element.tap()
    }
}
