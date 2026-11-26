import Foundation

struct StudyStore {
    let fileURL: URL
    let legacyDefaults: UserDefaults

    static func applicationStore() throws -> StudyStore {
        let directory = try FileManager.default.url(for: .applicationSupportDirectory,
                                                    in: .userDomainMask,
                                                    appropriateFor: nil, create: true)
            .appendingPathComponent("StudyBreakManagement", isDirectory: true)
        return StudyStore(fileURL: directory.appendingPathComponent("state-v2.json"),
                          legacyDefaults: .standard)
    }

    func load() throws -> StudyArchive {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return .migrating(legacyDefaults)
        }
        var archive = try JSONDecoder().decode(StudyArchive.self, from: Data(contentsOf: fileURL))
        guard archive.schemaVersion == 2 else { throw StoreError.unsupportedVersion }
        let session = archive.session
        let durations = [archive.totalStudySeconds, archive.previousStudySeconds,
                         session.accumulatedStudySeconds, session.remainingRestSeconds,
                         session.restDuration] + archive.records.map(\.studySeconds)
        let dates = [session.startedAt, session.segmentStartedAt, session.intervalStartedAt].compactMap { $0 }
            + archive.records.flatMap { [$0.startedAt, $0.endedAt] }
        let timelines = ([session.timeline] + archive.records.map(\.timeline)).compactMap { $0 }
        guard durations.allSatisfy({ $0.isFinite && $0 >= 0 }),
              AppSettings.durationRange.contains(archive.settings.restDuration),
              AppSettings.durationRange.contains(archive.settings.workDuration),
              session.studySecondsAtLastBreak.map({ (0...session.accumulatedStudySeconds).contains($0) }) ?? true,
              dates.allSatisfy({ $0.timeIntervalSince1970.isFinite }),
              timelines.allSatisfy(\.isValid),
              (session.timeline == nil) == (session.intervalStartedAt == nil),
              session.breakCount >= 0,
              !session.isActive || session.startedAt != nil,
              session.status != .running || session.segmentStartedAt != nil
                || session.studySuspendedInBackground else { throw StoreError.invalidData }
        archive.session.restoreWorkBlockBaseline()
        return archive
    }

    func save(_ archive: StudyArchive) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(archive).write(to: fileURL, options: .atomic)
    }

    enum StoreError: Error {
        case unsupportedVersion, invalidData
    }
}
