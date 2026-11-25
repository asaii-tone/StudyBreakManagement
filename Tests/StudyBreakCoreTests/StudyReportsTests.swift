import XCTest
@testable import StudyBreakCore

final class StudyReportsTests: XCTestCase {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        utc.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func record(_ endedAt: Date, seconds: Double, breaks: Int = 0) -> StudyRecord {
        StudyRecord(id: UUID(), startedAt: endedAt.addingTimeInterval(-seconds - 600),
                    endedAt: endedAt, studySeconds: seconds, breakCount: breaks)
    }

    func testYearHasTwelveMonthsIncludingEmptyMonths() {
        let reports = StudyReports(records: [record(date(2026, 3, 4), seconds: 60)], calendar: utc)
        let months = reports.months(inYearContaining: date(2026, 11, 11))
        XCTAssertEqual(months.count, 12)
        XCTAssertEqual(months.map { utc.component(.month, from: $0.start) }, Array(1...12))
        XCTAssertEqual(months[0].studySeconds, 0)
        XCTAssertEqual(months[2].studySeconds, 60)
        XCTAssertEqual(months[11].end, date(2027, 1, 1, 0))
    }

    func testMonthlyTotalsIncludeEveryRecordAndOnlyStudyTime() {
        let first = record(date(2026, 3, 3), seconds: 1800, breaks: 2)
        let other = record(date(2026, 3, 17), seconds: 600, breaks: 1)
        let reports = StudyReports(records: [first, other, record(date(2026, 4, 1), seconds: 100)], calendar: utc)
        let month = reports.month(containing: first.endedAt)
        XCTAssertEqual(month.studySeconds, 2400)
        XCTAssertEqual(month.recordCount, 2)
        XCTAssertEqual(month.recordedDayCount, 2)
        XCTAssertEqual(month.breakCount, 3)
    }

    func testMonthDetailDoesNotTruncateAfterThirtyRecords() {
        let records = (0..<45).map { record(date(2026, 3, 17).addingTimeInterval(Double($0)), seconds: 60) }
        let reports = StudyReports(records: records, calendar: utc)
        let month = reports.month(containing: date(2026, 3, 1))
        XCTAssertEqual(month.recordCount, 45)
        XCTAssertEqual(month.studySeconds, 2700)
        XCTAssertEqual(month.recordedDayCount, 1)
        XCTAssertEqual(reports.records(in: month.interval).count, 45)
    }

    func testLeapYearIncludesFebruaryTwentyNinth() {
        let reports = StudyReports(records: [record(date(2024, 2, 29), seconds: 90)], calendar: utc)
        let days = reports.days(inMonthContaining: date(2024, 2, 1))
        XCTAssertEqual(days.count, 29)
        XCTAssertEqual(days.last?.studySeconds, 90)
        XCTAssertEqual(days.last?.end, date(2024, 3, 1, 0))
        XCTAssertEqual(reports.days(inMonthContaining: date(2025, 2, 1)).count, 28)
    }

    func testPeriodEndBelongsOnlyToNextMonthAndYear() {
        let boundary = record(date(2027, 1, 1, 0), seconds: 60)
        let reports = StudyReports(records: [boundary], calendar: utc)
        let december = reports.month(containing: date(2026, 12, 1))
        let january = reports.month(containing: date(2027, 1, 1))
        XCTAssertEqual(december.studySeconds, 0)
        XCTAssertTrue(reports.records(in: december.interval).isEmpty)
        XCTAssertEqual(january.studySeconds, 60)
        XCTAssertEqual(reports.records(in: january.interval).map(\.id), [boundary.id])
    }

    func testSessionsCrossingMidnightAreAttributedToTheirEndDate() {
        let midnight = date(2026, 7, 1, 0)
        let session = StudyRecord(id: UUID(), startedAt: midnight.addingTimeInterval(-3600),
                                  endedAt: midnight.addingTimeInterval(600), studySeconds: 1200, breakCount: 1)
        let reports = StudyReports(records: [session], calendar: utc)
        XCTAssertEqual(reports.month(containing: date(2026, 6, 1)).studySeconds, 0)
        XCTAssertEqual(reports.month(containing: midnight).studySeconds, 1200)
        XCTAssertEqual(reports.days(inMonthContaining: midnight)[0].studySeconds, 1200)
    }

    func testAggregationUsesLocalCalendarTimeZone() {
        var tokyo = utc
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        let lateUTC = record(date(2026, 1, 31, 23), seconds: 120)
        let reports = StudyReports(records: [lateUTC], calendar: tokyo)
        let localFebruary = tokyo.date(from: DateComponents(year: 2026, month: 2, day: 1))!
        XCTAssertEqual(reports.month(containing: localFebruary).studySeconds, 120)
        XCTAssertEqual(reports.days(inMonthContaining: localFebruary)[0].studySeconds, 120)
    }

    func testDayBoundariesRespectDaylightSavingTime() {
        var newYork = utc
        newYork.timeZone = TimeZone(identifier: "America/New_York")!
        let march = newYork.date(from: DateComponents(year: 2026, month: 3, day: 1))!
        let reports = StudyReports(records: [], calendar: newYork)
        let days = reports.days(inMonthContaining: march)
        XCTAssertEqual(days.count, 31)
        XCTAssertEqual(days[7].end.timeIntervalSince(days[7].start), 23 * 3600)
        XCTAssertEqual(days[8].start, days[7].end)
        XCTAssertEqual(newYork.component(.hour, from: days[8].start), 0)
    }

    func testDetailRecordsAreNewestFirstWithoutChangingStoredOrder() {
        let early = record(date(2026, 3, 3), seconds: 60)
        let late = record(date(2026, 3, 17), seconds: 120)
        let source = [early, late]
        let reports = StudyReports(records: source, calendar: utc)
        let result = reports.records(in: reports.month(containing: early.endedAt).interval)
        XCTAssertEqual(result.map(\.id), [late.id, early.id])
        XCTAssertEqual(source.map(\.id), [early.id, late.id])
    }

    func testLegacyUndatedTotalsArePreservedButNeverAssignedToAChartMonth() {
        var archive = StudyArchive()
        archive.totalStudySeconds = 36_000
        archive.previousStudySeconds = 1200
        let reports = StudyReports(records: archive.records, calendar: utc)
        XCTAssertTrue(reports.months(inYearContaining: date(2026, 11, 11)).allSatisfy { $0.studySeconds == 0 })
        XCTAssertEqual(archive.totalStudySeconds, 36_000)
        XCTAssertEqual(archive.previousStudySeconds, 1200)
    }

    func testYearNavigationIncludesTodayAndAvailableRecords() {
        let today = date(2026, 11, 11)
        XCTAssertEqual(StudyReports(records: [], calendar: utc).availableYears(containing: today), 2026...2026)
        let reports = StudyReports(records: [record(date(2024, 1, 1), seconds: 60),
                                            record(date(2027, 1, 1), seconds: 60)], calendar: utc)
        XCTAssertEqual(reports.availableYears(containing: today), 2024...2027)
    }

    func testChartUnitsKeepSmallDurationsVisibleAndScaleToHours() {
        XCTAssertEqual(StudyChartUnit(maximumSeconds: 0), .seconds)
        XCTAssertEqual(StudyChartUnit(maximumSeconds: 59.5).value(for: 0.25), 0.25)
        XCTAssertEqual(StudyChartUnit(maximumSeconds: 60), .minutes)
        XCTAssertEqual(StudyChartUnit(maximumSeconds: 3599).value(for: 90), 1.5)
        XCTAssertEqual(StudyChartUnit(maximumSeconds: 3600), .hours)
        XCTAssertEqual(StudyChartUnit(maximumSeconds: 7200).value(for: 5400), 1.5)
    }
}
