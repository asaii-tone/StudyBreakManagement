import XCTest
import UIKit

final class StudyBreakManagementUITests: XCTestCase {
    @MainActor
    func testRestNotificationAndBackgroundRecovery() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launch()
        XCTAssertTrue(app.buttons["toggleTimer"].waitForExistence(timeout: 10))
        if app.buttons["finishSession"].exists { tap(app.buttons["finishSession"], in: app) }
        selectTab("設定", in: app)
        let notifications = app.switches["notificationsToggle"]
        if notifications.value as? String == "0" {
            notifications.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        }
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.alerts.buttons["許可"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
        if app.buttons["通知を許可する"].exists {
            app.buttons["通知を許可する"].tap()
            if allow.waitForExistence(timeout: 3) { allow.tap() }
        }
        app.buttons["restDurationSettings"].tap()
        app.buttons["restMinutes"].tap()
        app.buttons["0分"].tap()
        app.buttons["restSeconds"].tap()
        app.buttons["8秒"].tap()
        app.buttons["saveRestDuration"].tap()
        selectTab("学習", in: app)
        tap(app.buttons["toggleTimer"], in: app)
        tap(app.buttons["switchMode"], in: app)
        XCTAssertTrue(app.staticTexts["休憩中"].waitForExistence(timeout: 3))
        XCUIDevice.shared.press(.home)
        let notification = springboard.staticTexts["休憩が終わりました"]
        XCTAssertTrue(notification.waitForExistence(timeout: 15))
        app.activate()
        XCTAssertTrue(app.staticTexts["休憩が終わりました"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["toggleTimer"].label.contains("学習を再開"))
        capture("06-バックグラウンドの休憩終了", app: app)
        tap(app.buttons["finishSession"], in: app)
    }

    @MainActor
    func testAdaptiveLayout() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launch()
        XCTAssertTrue(app.buttons["toggleTimer"].waitForExistence(timeout: 10))
        capture("07-画面サイズ対応", app: app)
        if app.buttons["finishSession"].exists { tap(app.buttons["finishSession"], in: app) }
        tap(app.buttons["toggleTimer"], in: app)
        XCTAssertTrue(app.staticTexts["学習中"].waitForExistence(timeout: 5))
        tap(app.buttons["toggleTimer"], in: app)
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCUIDevice.shared.orientation = .landscapeLeft
            tap(app.buttons["toggleTimer"], in: app)
            tap(app.buttons["toggleTimer"], in: app)
            XCTAssertGreaterThan(app.frame.width, app.frame.height)
            capture("08-iPad横画面", app: app)
            XCUIDevice.shared.orientation = .portrait
        }
        tap(app.buttons["finishSession"], in: app)
        selectTab("記録", in: app)
        capture("09-記録の表示", app: app)
        selectTab("設定", in: app)
        capture("10-設定の表示", app: app)
    }

    @MainActor
    func testStudyPauseRelaunchSettingsRestAndRecord() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launch()
        XCTAssertTrue(app.buttons["toggleTimer"].waitForExistence(timeout: 10))
        if app.buttons["finishSession"].exists { tap(app.buttons["finishSession"], in: app) }
        capture("01-学習を始める", app: app)

        tap(app.buttons["toggleTimer"], in: app)
        XCTAssertTrue(app.staticTexts["学習中"].waitForExistence(timeout: 3))
        let elapsed = app.staticTexts["timerValue"]
        let advanced = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != %@", "0秒"), object: elapsed)
        XCTAssertEqual(XCTWaiter.wait(for: [advanced], timeout: 5), .completed)
        tap(app.buttons["toggleTimer"], in: app)
        XCTAssertTrue(app.staticTexts["一時停止中"].exists)
        let pausedValue = elapsed.value as? String

        selectTab("記録", in: app)
        XCTAssertTrue(app.staticTexts["計測中の学習"].exists)
        selectTab("学習", in: app)
        XCTAssertEqual(elapsed.value as? String, pausedValue)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["一時停止中"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["timerValue"].value as? String, pausedValue)

        selectTab("設定", in: app)
        let notifications = app.switches["notificationsToggle"]
        if notifications.value as? String == "1" {
            notifications.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        }
        XCTAssertEqual(notifications.value as? String, "0")
        app.buttons["restDurationSettings"].tap()
        app.buttons["5分"].tap()
        app.buttons["saveRestDuration"].tap()
        capture("02-設定", app: app)
        XCTAssertTrue(app.buttons["restDurationSettings"].label.contains("5分0秒"))

        selectTab("学習", in: app)
        tap(app.buttons["switchMode"], in: app)
        XCTAssertTrue(app.staticTexts["休憩中"].waitForExistence(timeout: 3))
        capture("03-休憩", app: app)
        tap(app.buttons["toggleTimer"], in: app)
        XCTAssertTrue(app.staticTexts["一時停止中"].exists)
        tap(app.buttons["finishSession"], in: app)
        XCTAssertTrue(app.staticTexts["準備できました"].waitForExistence(timeout: 3))
        selectTab("記録", in: app)
        XCTAssertTrue(app.staticTexts["休憩 1回"].exists)
        capture("04-学習の記録", app: app)
        selectTab("ガイド", in: app)
        app.buttons["はじめの3ステップ"].tap()
        XCTAssertTrue(app.staticTexts["1. 学習を始める"].exists)
        capture("05-ガイド", app: app)
    }

    @MainActor
    private func selectTab(_ name: String, in app: XCUIApplication) {
        let phoneTab = app.tabBars.buttons[name]
        if phoneTab.exists {
            phoneTab.tap()
        } else if app.buttons[name].firstMatch.exists {
            app.buttons[name].firstMatch.tap()
        } else {
            app.cells[name].firstMatch.tap()
        }
    }

    @MainActor
    private func tap(_ element: XCUIElement, in app: XCUIApplication,
                     file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<3 where !element.isHittable { app.swipeUp() }
        for _ in 0..<3 where !element.isHittable { app.swipeDown() }
        XCTAssertTrue(element.isHittable, file: file, line: line)
        element.tap()
    }

    @MainActor
    private func capture(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
