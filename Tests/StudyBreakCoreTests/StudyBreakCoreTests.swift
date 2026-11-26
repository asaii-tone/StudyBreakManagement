import XCTest
@testable import StudyBreakCore

final class StudyBreakCoreTests: XCTestCase {
    private let origin = Date(timeIntervalSince1970: 1_700_000_000)
    private func date(_ seconds: Double) -> Date { origin.addingTimeInterval(seconds) }

    func testElapsedTimeDoesNotDependOnRefreshFrequency() {
        var session = StudySession()
        session.start(at: origin)
        for tick in 0..<100 { _ = session.studySeconds(at: date(Double(tick) / 20)) }
        XCTAssertEqual(session.studySeconds(at: date(86_400.25)), 86_400.25, accuracy: 0.001)
    }

    func testPauseAndResumeExcludePausedTime() {
        var session = StudySession()
        session.start(at: origin)
        session.pause(at: date(20))
        XCTAssertEqual(session.studySeconds(at: date(200)), 20)
        session.start(at: date(300))
        XCTAssertEqual(session.studySeconds(at: date(315)), 35)
    }

    func testRepeatedStartDoesNotResetRunningTime() {
        var session = StudySession()
        session.start(at: origin)
        session.start(at: date(20))
        XCTAssertEqual(session.studySeconds(at: date(30)), 30)
    }

    func testRestNeverCountsAsStudyAndCanBeEndedEarly() {
        var session = StudySession()
        session.start(at: origin)
        session.beginRest(duration: 600, at: date(120))
        XCTAssertEqual(session.studySeconds(at: date(200)), 120)
        XCTAssertEqual(session.restSeconds(at: date(200)), 520)
        session.beginStudy(at: date(200))
        XCTAssertEqual(session.studySeconds(at: date(230)), 150)
        XCTAssertEqual(session.breakCount, 1)
        XCTAssertNil(session.restDeadline)
    }

    func testRestCompletionIsDeliveredOnceAndWaitsForResume() {
        var session = StudySession()
        session.start(at: origin)
        session.beginRest(duration: 10, at: date(20))
        XCTAssertFalse(session.completeRestIfNeeded(at: date(29)))
        XCTAssertTrue(session.completeRestIfNeeded(at: date(30)))
        XCTAssertFalse(session.completeRestIfNeeded(at: date(31)))
        XCTAssertEqual(session.status, .paused)
        XCTAssertEqual(session.mode, .study)
        XCTAssertEqual(session.studySeconds(at: date(3600)), 20)
        session.start(at: date(3600))
        XCTAssertEqual(session.studySeconds(at: date(3610)), 30)
    }

    func testPausedRestMovesTheDeadlineOnResume() {
        var session = StudySession()
        session.start(at: origin)
        session.beginRest(duration: 60, at: date(10))
        session.pause(at: date(20))
        XCTAssertNil(session.restDeadline)
        XCTAssertEqual(session.restSeconds(at: date(1000)), 50)
        session.start(at: date(1000))
        XCTAssertEqual(session.restDeadline, date(1050))
    }

    func testBackgroundStudyCanBeExcludedAcrossSaveAndRelaunch() throws {
        var session = StudySession()
        session.start(at: origin)
        session.enterBackground(at: date(12), countsStudy: false)
        var restored = try JSONDecoder().decode(StudySession.self, from: JSONEncoder().encode(session))
        XCTAssertEqual(restored.studySeconds(at: date(300)), 12)
        restored.enterForeground(at: date(300))
        XCTAssertEqual(restored.studySeconds(at: date(315)), 27)
        restored.enterForeground(at: date(310))
        XCTAssertEqual(restored.studySeconds(at: date(315)), 27)
    }

    func testBackgroundStudyCanContinueAcrossSaveAndRelaunch() throws {
        var session = StudySession()
        session.start(at: origin)
        session.enterBackground(at: date(12), countsStudy: true)
        var restored = try JSONDecoder().decode(StudySession.self, from: JSONEncoder().encode(session))
        restored.enterForeground(at: date(315))
        XCTAssertEqual(restored.studySeconds(at: date(315)), 315)
    }

    func testRestAlwaysContinuesInBackground() {
        var session = StudySession()
        session.start(at: origin)
        session.beginRest(duration: 30, at: date(20))
        session.enterBackground(at: date(25), countsStudy: false)
        session.enterForeground(at: date(1000))
        XCTAssertTrue(session.completeRestIfNeeded(at: date(1000)))
        XCTAssertEqual(session.studySeconds(at: date(1000)), 20)
    }

    func testFinishRecordsStudyOnlyAndCannotDoubleCount() {
        var archive = StudyArchive()
        archive.totalStudySeconds = 100
        archive.session.start(at: origin)
        archive.session.beginRest(duration: 60, at: date(20))
        XCTAssertTrue(archive.finishSession(at: date(50)))
        XCTAssertFalse(archive.finishSession(at: date(60)))
        XCTAssertEqual(archive.previousStudySeconds, 20)
        XCTAssertEqual(archive.totalStudySeconds, 120)
        XCTAssertEqual(archive.records.count, 1)
        XCTAssertEqual(archive.records[0].breakCount, 1)
        XCTAssertEqual(archive.session.status, .idle)
    }

    func testMultipleStudyAndRestCyclesAccumulateCorrectly() {
        var archive = StudyArchive()
        archive.session.start(at: origin)
        archive.session.beginRest(duration: 10, at: date(20))
        archive.session.beginStudy(at: date(25))
        archive.session.beginRest(duration: 10, at: date(35))
        archive.session.completeRestIfNeeded(at: date(45))
        archive.session.start(at: date(55))
        archive.finishSession(at: date(60))
        XCTAssertEqual(archive.totalStudySeconds, 35)
        XCTAssertEqual(archive.records.first?.breakCount, 2)
    }

    func testWorkBlockResetsAtRestAndExcludesPausedAndBackgroundTime() throws {
        try withStore { store, _ in
            var archive = StudyArchive()
            archive.session.start(at: origin)
            archive.session.pause(at: date(20))
            archive.session.start(at: date(35))
            XCTAssertEqual(archive.session.workBlockSeconds(at: date(55)), 40)
            archive.session.beginRest(duration: 30, at: date(55))
            XCTAssertEqual(archive.session.workBlockSeconds(at: date(60)), 0)
            archive.session.beginStudy(at: date(65))
            archive.session.enterBackground(at: date(72), countsStudy: false)
            try store.save(archive)

            archive = try store.load()
            archive.session.enterForeground(at: date(100))
            XCTAssertEqual(archive.session.workBlockSeconds(at: date(105)), 12)
            XCTAssertEqual(archive.session.studySeconds(at: date(105)), 52)
            archive.session.beginRest(duration: 10, at: date(105))
            XCTAssertTrue(archive.session.completeRestIfNeeded(at: date(125)))
            XCTAssertEqual(archive.session.workBlockSeconds(at: date(125)), 0)
            archive.session.start(at: date(130))
            XCTAssertEqual(archive.session.workBlockSeconds(at: date(133)), 3)
            XCTAssertEqual(archive.session.studySeconds(at: date(133)), 55)
        }
    }

    func testTimelineSurvivesRelaunchAndSeparatesWorkRestAndPauses() throws {
        try withStore { store, _ in
            var archive = StudyArchive()
            let timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
            archive.session.start(at: origin, timeZone: timeZone)
            archive.session.beginRest(duration: 60, at: date(20))
            archive.session.pause(at: date(30))
            archive.session.start(at: date(50))
            archive.session.beginStudy(at: date(65))
            archive.session.enterBackground(at: date(85), countsStudy: false)
            try store.save(archive)
            archive = try store.load()
            archive.session.enterForeground(at: date(115))
            archive.session.pause(at: date(130))
            archive.session.start(at: date(140))
            XCTAssertTrue(archive.finishSession(at: date(150)))
            try store.save(archive)

            let record = try XCTUnwrap(try store.load().records.first)
            let timeline = try XCTUnwrap(record.timeline)
            XCTAssertEqual(record.studySeconds, 65)
            XCTAssertEqual(timeline.timeZoneIdentifier, "Asia/Tokyo")
            XCTAssertEqual(timeline.plannedBreakSeconds, [60])
            XCTAssertEqual(timeline.intervals.map(\.kind), [
                .study, .rest, .paused, .rest, .study, .backgroundExcluded, .study, .paused, .study
            ])
            XCTAssertEqual(timeline.intervals.map(\.startedAt), [0, 20, 30, 50, 65, 85, 115, 130, 140].map(date))
            XCTAssertEqual(timeline.intervals.map(\.endedAt), [20, 30, 50, 65, 85, 115, 130, 140, 150].map(date))
            XCTAssertEqual(timeline.intervals.map(\.breakNumber), [nil, 1, 1, 1, nil, nil, nil, nil, nil])
        }
    }

    func testTimelineCapsRestAtDeadlineEvenIfItIsHandledLate() throws {
        for reconcilesBeforeFinish in [false, true] {
            var archive = StudyArchive()
            archive.session.start(at: origin)
            archive.session.beginRest(duration: 30, at: date(20))
            if reconcilesBeforeFinish {
                XCTAssertTrue(archive.session.completeRestIfNeeded(at: date(80)))
            }
            XCTAssertTrue(archive.finishSession(at: date(100)))
            let record = try XCTUnwrap(archive.records.first)
            let timeline = try XCTUnwrap(record.timeline)
            XCTAssertEqual(record.studySeconds, 20)
            XCTAssertEqual(timeline.intervals, [
                StudyInterval(kind: .study, startedAt: origin, endedAt: date(20), breakNumber: nil),
                StudyInterval(kind: .rest, startedAt: date(20), endedAt: date(50), breakNumber: 1),
                StudyInterval(kind: .paused, startedAt: date(50), endedAt: date(100), breakNumber: nil)
            ])
        }
    }

    func testResetIsBlockedDuringSessionAndPreservesSettings() {
        var archive = StudyArchive()
        archive.settings.restDuration = 300
        archive.totalStudySeconds = 100
        archive.session.start(at: origin)
        archive.resetHistory()
        XCTAssertEqual(archive.totalStudySeconds, 100)
        archive.finishSession(at: date(20))
        archive.resetHistory()
        XCTAssertEqual(archive.totalStudySeconds, 0)
        XCTAssertEqual(archive.previousStudySeconds, 0)
        XCTAssertTrue(archive.records.isEmpty)
        XCTAssertEqual(archive.settings.restDuration, 300)
    }

    func testNegativeClockAdjustmentCannotProduceNegativeTime() {
        var session = StudySession()
        session.start(at: origin)
        XCTAssertEqual(session.studySeconds(at: date(-3600)), 0)
        session.beginRest(duration: 60, at: origin)
        XCTAssertEqual(session.restSeconds(at: date(-3600)), 60)
    }

    func testZeroLengthRestIsRejected() {
        var session = StudySession()
        session.start(at: origin)
        session.beginRest(duration: 0, at: date(10))
        XCTAssertEqual(session.mode, .study)
        XCTAssertEqual(session.studySeconds(at: date(20)), 20)
    }

    func testTimeFormattingHandlesHoursAndCountdownRounding() {
        XCTAssertEqual(StudyTimeText.clock(3661), "01:01:01")
        XCTAssertEqual(StudyTimeText.clock(0.1, roundingUp: true), "00:00:01")
        XCTAssertEqual(StudyTimeText.clock(-1), "00:00:00")
        XCTAssertEqual(StudyTimeText.clock(.infinity), "00:00:00")
        XCTAssertEqual(StudyTimeText.duration(3661), "1時間1分")
    }

    func testLegacyMigrationPreservesTotalsAndExplicitFalseSettings() throws {
        try withStore { store, defaults in
            defaults.set([45.5, 3600.25, 120.0], forKey: "studyTime")
            defaults.set(300.0, forKey: "maxValue")
            defaults.set(false, forKey: "isAlarmOn")
            defaults.set(false, forKey: "isVibrationOn")
            defaults.set(false, forKey: "isProgressBarOn")
            defaults.set(false, forKey: "isBackgroundActionOn")
            defaults.set(1313, forKey: "soundID")
            let archive = try store.load()
            XCTAssertEqual(archive.previousStudySeconds, 45.5)
            XCTAssertEqual(archive.totalStudySeconds, 3600.25)
            XCTAssertEqual(archive.settings.restDuration, 300)
            XCTAssertFalse(archive.settings.alarmOn)
            XCTAssertFalse(archive.settings.vibrationOn)
            XCTAssertFalse(archive.settings.progressBarOn)
            XCTAssertFalse(archive.settings.countsStudyInBackground)
            XCTAssertEqual(archive.settings.soundName, "Bell")
            XCTAssertTrue(archive.records.isEmpty)
            XCTAssertEqual(defaults.array(forKey: "studyTime")?.count, 3)
        }
    }

    func testFreshInstallUsesDefaultsAndMalformedLegacyDataIsSafe() throws {
        try withStore { store, defaults in
            XCTAssertEqual(try store.load().settings, AppSettings())
            defaults.set(["invalid", -1, 0], forKey: "studyTime")
            defaults.set(-30, forKey: "maxValue")
            defaults.set(-1, forKey: "soundID")
            let archive = try store.load()
            XCTAssertEqual(archive.totalStudySeconds, 0)
            XCTAssertEqual(archive.previousStudySeconds, 0)
            XCTAssertEqual(archive.settings, AppSettings())
        }
    }

    func testMigrationIsNotRepeatedAfterNewFileIsSaved() throws {
        try withStore { store, defaults in
            defaults.set([10, 200, 300], forKey: "studyTime")
            var archive = try store.load()
            archive.resetHistory()
            try store.save(archive)
            defaults.set([100, 9999, 600], forKey: "studyTime")
            XCTAssertEqual(try store.load(), archive)
        }
    }

    func testInvalidLegacyRestOverrideFallsBackToStoredRest() throws {
        try withStore { store, defaults in
            defaults.set([10, 200, 120], forKey: "studyTime")
            defaults.set(0, forKey: "maxValue")
            XCTAssertEqual(try store.load().settings.restDuration, 120)
        }
    }

    func testArchiveRoundTripRestoresActiveSession() throws {
        try withStore { store, _ in
            var archive = StudyArchive()
            archive.session.start(at: origin)
            archive.session.beginRest(duration: 300, at: date(100))
            try store.save(archive)
            let restored = try store.load()
            XCTAssertEqual(restored, archive)
            XCTAssertEqual(restored.session.restSeconds(at: date(150)), 250)
        }
    }

    func testArchiveWithoutTimelineKeepsOldRecordsAndActiveSession() throws {
        try withStore { store, _ in
            var archive = StudyArchive()
            archive.session.start(at: origin)
            archive.previousStudySeconds = 15
            archive.totalStudySeconds = 15
            archive.records = [StudyRecord(id: UUID(), startedAt: date(-20), endedAt: date(-5),
                                           studySeconds: 15, breakCount: 0)]
            var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(archive)) as? [String: Any])
            var oldSession = try XCTUnwrap(json["session"] as? [String: Any])
            oldSession.removeValue(forKey: "timeline")
            oldSession.removeValue(forKey: "intervalStartedAt")
            json["session"] = oldSession
            try JSONSerialization.data(withJSONObject: json).write(to: store.fileURL)

            var restored = try store.load()
            XCTAssertEqual(restored.records, archive.records)
            restored.session.pause(at: date(20))
            restored.session.start(at: date(30))
            XCTAssertTrue(restored.finishSession(at: date(40)))
            XCTAssertEqual(restored.totalStudySeconds, 45)
            XCTAssertEqual(restored.records.first?.studySeconds, 30)
            XCTAssertNil(restored.records.first?.timeline)
            restored.session.start(at: date(50))
            XCTAssertTrue(restored.finishSession(at: date(60)))
            XCTAssertNotNil(restored.records.first?.timeline)
        }
    }

    func testWorkTargetDefaultsForExistingArchivesAndUsesTheLatestBlock() throws {
        try withStore { store, _ in
            var archive = StudyArchive()
            archive.session.start(at: origin)
            archive.session.beginRest(duration: 15, at: date(90))
            archive.session.beginStudy(at: date(100))
            archive.session.pause(at: date(130))
            var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(archive)) as? [String: Any])
            var oldSession = try XCTUnwrap(json["session"] as? [String: Any])
            oldSession.removeValue(forKey: "studySecondsAtLastBreak")
            json["session"] = oldSession
            try JSONSerialization.data(withJSONObject: json).write(to: store.fileURL)

            var restored = try store.load()
            XCTAssertEqual(restored.settings.workDuration, 3_000)
            XCTAssertEqual(restored.session.workBlockSeconds(at: date(130)), 30)
            restored.settings.workDuration = 25 * 60
            try store.save(restored)
            XCTAssertEqual(try store.load(), restored)
        }
    }

    func testCorruptFileFailsWithoutOverwritingOriginalData() throws {
        try withStore { store, _ in
            let data = Data("broken data".utf8)
            try data.write(to: store.fileURL)
            XCTAssertThrowsError(try store.load())
            XCTAssertEqual(try Data(contentsOf: store.fileURL), data)
        }
    }

    func testUnknownArchiveVersionIsRejected() throws {
        try withStore { store, _ in
            var archive = StudyArchive()
            archive.schemaVersion = 999
            try store.save(archive)
            XCTAssertThrowsError(try store.load())
        }
    }

    private func withStore(_ body: (StudyStore, UserDefaults) throws -> Void) throws {
        let name = "StudyBreakCoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            defaults.removePersistentDomain(forName: name)
            try? FileManager.default.removeItem(at: directory)
        }
        try body(StudyStore(fileURL: directory.appendingPathComponent("state.json"), legacyDefaults: defaults), defaults)
    }
}
