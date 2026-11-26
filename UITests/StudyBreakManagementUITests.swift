import XCTest
import UIKit

final class StudyBreakManagementUITests: XCTestCase {
    @MainActor
    func testMonthlyChartDrillsDownToDayAndRecord() throws {
        continueAfterFailure = false
        let app = try launchReportFixture()
        selectTab("記録", in: app)
        let year = Calendar(identifier: .gregorian).component(.year, from: Date())
        XCTAssertTrue(app.staticTexts["reportYear"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["reportYear"].label, "\(year)年")
        capture("11-月別グラフ", app: app)

        let monthlyPlot = app.otherElements["monthChartPlot"].firstMatch
        XCTAssertTrue(monthlyPlot.waitForExistence(timeout: 5))
        monthlyPlot.coordinate(withNormalizedOffset: CGVector(dx: 2.5 / 12, dy: 0.5)).tap()
        XCTAssertTrue(app.navigationBars["\(year)年3月"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["monthStudyTotal"].label, "5時間40分")
        capture("12-月の詳細", app: app)

        let dailyPlot = app.otherElements["dayChartPlot"].firstMatch
        XCTAssertTrue(dailyPlot.waitForExistence(timeout: 5))
        dailyPlot.coordinate(withNormalizedOffset: CGVector(dx: 2.5 / 31, dy: 0.5)).tap()
        let firstRecord = app.buttons["periodRecord-00000000-0000-0000-0000-000000000001"]
        tap(firstRecord, in: app)
        XCTAssertTrue(app.navigationBars["記録の詳細"].waitForExistence(timeout: 5))
        let duration = app.descendants(matching: .any)["recordStudyDuration"].firstMatch
        XCTAssertTrue(duration.waitForExistence(timeout: 3))
        XCTAssertTrue(duration.label.contains("00:30:00") || app.staticTexts["00:30:00"].exists)
        capture("13-個別記録", app: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["showWholeMonth"], in: app)
        tap(app.buttons["closeMonthlyReport"], in: app)
        tap(app.buttons["previousReportYear"], in: app)
        XCTAssertEqual(app.staticTexts["reportYear"].label, "\(year - 1)年")
        tap(app.buttons["nextReportYear"], in: app)
        XCTAssertEqual(app.staticTexts["reportYear"].label, "\(year)年")
        XCTAssertFalse(app.tabBars.buttons["ガイド"].exists)
    }

    @MainActor
    func testLegacyOnlyArchiveShowsEmptyMonthlyDetail() throws {
        continueAfterFailure = false
        let app = try launchReportFixture(legacyOnly: true)
        selectTab("記録", in: app)
        let plot = app.otherElements["monthChartPlot"].firstMatch
        XCTAssertTrue(plot.waitForExistence(timeout: 5))
        plot.coordinate(withNormalizedOffset: CGVector(dx: 0.5 / 12, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["monthStudyTotal"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["monthStudyTotal"].label, "0秒")
        let empty = app.staticTexts["この月の記録はありません"]
        for _ in 0..<3 where !empty.isHittable { app.swipeUp() }
        XCTAssertTrue(empty.exists)
        capture("14-記録のない月", app: app)
    }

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
        selectTab("作業", in: app)
        tap(app.buttons["toggleTimer"], in: app)
        tap(app.buttons["switchMode"], in: app)
        XCTAssertTrue(app.staticTexts["休憩中"].waitForExistence(timeout: 3))
        XCUIDevice.shared.press(.home)
        let notification = springboard.staticTexts["休憩終了"]
        XCTAssertTrue(notification.waitForExistence(timeout: 25))
        app.activate()
        XCTAssertTrue(app.staticTexts["休憩終了"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["toggleTimer"].label.contains("再開"))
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
        XCTAssertTrue(app.staticTexts["作業中"].waitForExistence(timeout: 5))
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
        capture("01-作業を始める", app: app)

        tap(app.buttons["toggleTimer"], in: app)
        XCTAssertTrue(app.staticTexts["作業中"].waitForExistence(timeout: 3))
        let elapsed = app.staticTexts["timerValue"]
        let advanced = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != %@", "0秒"), object: elapsed)
        XCTAssertEqual(XCTWaiter.wait(for: [advanced], timeout: 5), .completed)
        tap(app.buttons["toggleTimer"], in: app)
        XCTAssertTrue(app.staticTexts["一時停止中"].exists)
        let pausedValue = elapsed.value as? String

        selectTab("記録", in: app)
        let liveTime = app.staticTexts["計測中"]
        for _ in 0..<3 where !liveTime.exists { app.swipeUp() }
        XCTAssertTrue(liveTime.exists)
        selectTab("作業", in: app)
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

        selectTab("作業", in: app)
        tap(app.buttons["switchMode"], in: app)
        XCTAssertTrue(app.staticTexts["休憩中"].waitForExistence(timeout: 3))
        capture("03-休憩", app: app)
        tap(app.buttons["toggleTimer"], in: app)
        XCTAssertTrue(app.staticTexts["一時停止中"].exists)
        tap(app.buttons["finishSession"], in: app)
        XCTAssertTrue(app.staticTexts["記録しました"].waitForExistence(timeout: 3))
        selectTab("記録", in: app)
        let recordedBreak = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "recentRecord-", "休憩 1回")).firstMatch
        for _ in 0..<3 where !recordedBreak.exists { app.swipeUp() }
        XCTAssertTrue(recordedBreak.exists)
        capture("04-作業の記録", app: app)
        selectTab("設定", in: app)
        tap(app.buttons["プライバシー"], in: app)
        XCTAssertTrue(app.navigationBars["プライバシー"].waitForExistence(timeout: 3))
        capture("05-プライバシー", app: app)
    }

    @MainActor
    func testWorkGoalPromptsBreakAndStartsFreshAfterRest() throws {
        continueAfterFailure = false
        let app = try launchReportFixture(legacyOnly: true, pausedWorkSeconds: 25 * 60 - 5)

        selectTab("設定", in: app)
        let workDuration = app.buttons["workDurationSettings"]
        XCTAssertTrue(workDuration.label.contains("50分0秒"))
        tap(workDuration, in: app)
        tap(app.buttons["25分"], in: app)
        tap(app.buttons["saveWorkDuration"], in: app)
        XCTAssertTrue(workDuration.label.contains("25分0秒"))

        selectTab("作業", in: app)
        tap(app.buttons["toggleTimer"], in: app)
        let complete = app.descendants(matching: .any)["workGoalComplete"].firstMatch
        XCTAssertTrue(complete.waitForExistence(timeout: 12))
        XCTAssertTrue(app.staticTexts["作業中"].exists)
        XCTAssertTrue(app.buttons["switchMode"].isEnabled)
        capture("15-作業時間の達成", app: app)

        tap(app.buttons["switchMode"], in: app)
        XCTAssertTrue(app.staticTexts["休憩中"].waitForExistence(timeout: 3))
        XCTAssertFalse(complete.exists)
        capture("16-休憩の残り時間", app: app)
        tap(app.buttons["switchMode"], in: app)
        XCTAssertTrue(app.staticTexts["作業中"].exists)
        XCTAssertFalse(complete.exists)
    }

    @MainActor
    func testOneSecondSessionCanBeRecordedBeforeTheWorkGuideEnds() throws {
        continueAfterFailure = false
        let app = try launchReportFixture(legacyOnly: true, pausedWorkSeconds: 1)

        XCTAssertEqual(app.staticTexts["timerValue"].value as? String, "1秒")
        XCTAssertFalse(app.staticTexts["休憩まで"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["workGoalComplete"].firstMatch.exists)
        tap(app.buttons["finishSession"], in: app)
        XCTAssertTrue(app.staticTexts["記録しました"].waitForExistence(timeout: 3))

        selectTab("記録", in: app)
        let record = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "recentRecord-")).firstMatch
        tap(record, in: app)
        let duration = app.descendants(matching: .any)["recordStudyDuration"].firstMatch
        XCTAssertTrue(duration.waitForExistence(timeout: 3))
        XCTAssertTrue(duration.label.contains("00:00:01") || app.staticTexts["00:00:01"].exists)
    }

    @MainActor
    private func launchReportFixture(legacyOnly: Bool = false,
                                     pausedWorkSeconds: Double? = nil) throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launchEnvironment["STUDYBREAK_UI_TEST_ID"] = UUID().uuidString
        let calendar = Calendar(identifier: .gregorian)
        let year = calendar.component(.year, from: Date())
        var records: [[String: Any]] = []
        func add(_ year: Int, _ month: Int, _ day: Int, seconds: Double, identifier: Int) {
            let end = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
                .addingTimeInterval(Double(identifier))
            records.append(["id": String(format: "00000000-0000-0000-0000-%012d", identifier),
                            "startedAt": end.addingTimeInterval(-seconds - 600).timeIntervalSinceReferenceDate,
                            "endedAt": end.timeIntervalSinceReferenceDate,
                            "studySeconds": seconds, "breakCount": 1])
        }
        if !legacyOnly {
            add(year, 3, 3, seconds: 1800, identifier: 1)
            for index in 2...32 { add(year, 3, 17, seconds: 600, identifier: index) }
            for month in 1...11 where month != 3 {
                add(year, month, 12, seconds: Double(1800 + month * 600), identifier: 100 + month)
            }
            add(year - 1, 12, 20, seconds: 1200, identifier: 200)
        }
        var session: [String: Any] = ["id": UUID().uuidString, "mode": "study", "status": "idle",
            "accumulatedStudySeconds": 0, "remainingRestSeconds": 0, "restDuration": 600,
            "breakCount": 0, "studySuspendedInBackground": false]
        if let pausedWorkSeconds {
            session["status"] = "paused"
            session["startedAt"] = Date().addingTimeInterval(-pausedWorkSeconds).timeIntervalSinceReferenceDate
            session["accumulatedStudySeconds"] = pausedWorkSeconds
        }
        let settings: [String: Any] = ["restDuration": 600, "alarmOn": true, "vibrationOn": true,
            "progressBarOn": true, "countsStudyInBackground": true, "notificationsOn": false,
            "keepsScreenAwake": false, "soundID": 1151]
        let archive: [String: Any] = ["schemaVersion": 2, "session": session, "settings": settings,
            "records": records, "previousStudySeconds": 1200,
            "totalStudySeconds": 36_000 + records.reduce(0.0) { $0 + ($1["studySeconds"] as! Double) }]
        app.launchEnvironment["STUDYBREAK_UI_TEST_ARCHIVE"] = String(data: try JSONSerialization.data(withJSONObject: archive), encoding: .utf8)
        app.launch()
        XCTAssertTrue(app.buttons["toggleTimer"].waitForExistence(timeout: 10))
        return app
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
