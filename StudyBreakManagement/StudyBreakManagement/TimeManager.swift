import SwiftUI
import Combine
import AudioToolbox
import UserNotifications

@MainActor
final class TimeManager: ObservableObject {
    @Published private(set) var archive: StudyArchive
    private var now = Date()
    @Published private(set) var notificationStatus: UNAuthorizationStatus = .notDetermined
    @Published private(set) var notificationError: String?
    @Published private(set) var storageError: String?
    @Published private(set) var storageAvailable = true
    @Published var selectedTab = 0
    @Published var restDidFinish = false

    private let store: StudyStore?
    private let center = UNUserNotificationCenter.current()
    private let notificationDelegate = ForegroundNotificationDelegate()
    private var notificationTask: Task<Void, Never>?
    private var notificationIdentifier: String?
    private var isForeground = false

    var session: StudySession { archive.session }
    var settings: AppSettings { archive.settings }

    init() {
        let date = Date()
        var loadedStore: StudyStore?
        var loadedArchive = StudyArchive()
        var loadFailed = false
        do {
            let candidate = try Self.makeStore()
            loadedArchive = try candidate.load()
            loadedStore = candidate
        } catch {
            loadFailed = true
        }
        loadedArchive.session.enterForeground(at: date)
        restDidFinish = loadedArchive.session.completeRestIfNeeded(at: date)
        archive = loadedArchive
        store = loadedStore
        now = date
        if loadFailed {
            storageAvailable = false
            storageError = "保存データを読み込めませんでした。元のデータは保持されています。アプリを再起動してお試しください。"
        }
        center.delegate = notificationDelegate
        center.removeAllPendingNotificationRequests()
        persist()
    }

    func tick() {
        guard isForeground, session.status == .running else { return }
        now = Date()
        if archive.session.completeRestIfNeeded(at: now) {
            restDidFinish = true
            updateNotification()
            if settings.alarmOn { AudioServicesPlaySystemSound(settings.soundID) }
            if settings.vibrationOn { AudioServicesPlaySystemSound(kSystemSoundID_Vibrate) }
            updateScreenAwake()
            persist()
        }
    }

    func toggleRunning() {
        guard storageAvailable else { return }
        now = Date()
        if archive.session.completeRestIfNeeded(at: now) {
            restDidFinish = true
            didChangeSession()
            return
        }
        if session.status == .running {
            archive.session.pause(at: now)
        } else {
            archive.session.start(at: now)
            restDidFinish = false
        }
        didChangeSession(askNotificationPermission: session.mode == .rest && session.status == .running)
    }

    func switchMode() {
        guard storageAvailable, session.isActive else { return }
        now = Date()
        if session.mode == .study {
            archive.session.beginRest(duration: settings.restDuration, at: now)
        } else {
            archive.session.beginStudy(at: now)
        }
        restDidFinish = false
        didChangeSession(askNotificationPermission: session.mode == .rest)
    }

    func finish() {
        guard storageAvailable else { return }
        now = Date()
        guard archive.finishSession(at: now) else { return }
        restDidFinish = false
        didChangeSession()
    }

    func resetHistory() {
        guard storageAvailable, !session.isActive else { return }
        archive.resetHistory()
        persist()
    }

    func binding<Value>(for keyPath: WritableKeyPath<AppSettings, Value>) -> Binding<Value> {
        Binding(get: { self.settings[keyPath: keyPath] }, set: { value in
            guard self.storageAvailable else { return }
            let wasEnabled = self.settings.notificationsOn
            self.archive.settings[keyPath: keyPath] = value
            self.persist()
            self.updateScreenAwake()
            self.updateNotification(askPermission: !wasEnabled && self.settings.notificationsOn)
        })
    }

    func setDuration(_ duration: TimeInterval, for keyPath: WritableKeyPath<AppSettings, TimeInterval>) {
        guard storageAvailable, AppSettings.durationRange.contains(duration) else { return }
        archive.settings[keyPath: keyPath] = duration
        persist()
    }

    func previewSound(_ sound: AlarmSound) {
        binding(for: \.soundID).wrappedValue = sound.id
        AudioServicesPlaySystemSound(sound.id)
    }

    func handleScenePhase(_ phase: ScenePhase) {
        now = Date()
        switch phase {
        case .active:
            archive.session.enterForeground(at: now)
            if archive.session.completeRestIfNeeded(at: now) { restDidFinish = true }
            isForeground = true
            updateNotification()
        case .background:
            isForeground = false
            archive.session.enterBackground(at: now, countsStudy: settings.countsStudyInBackground)
        case .inactive:
            isForeground = false
        @unknown default:
            isForeground = false
        }
        updateScreenAwake()
        persist()
    }

    func retrySaving() { persist() }
    func refreshNotificationStatus() { updateNotification() }
    func requestNotificationPermission() { updateNotification(askPermission: true) }

    private static func makeStore() throws -> StudyStore {
        #if DEBUG
        // UI tests use a separate, disposable archive, never the user's saved records.
        let environment = ProcessInfo.processInfo.environment
        if let identifier = environment["STUDYBREAK_UI_TEST_ID"], UUID(uuidString: identifier) != nil {
            let directory = FileManager.default.temporaryDirectory
                .appendingPathComponent("StudyBreakUITests", isDirectory: true)
                .appendingPathComponent(identifier, isDirectory: true)
            guard let defaults = UserDefaults(suiteName: "StudyBreakUITests.\(identifier)") else {
                throw StudyStore.StoreError.invalidData
            }
            let store = StudyStore(fileURL: directory.appendingPathComponent("state-v2.json"), legacyDefaults: defaults)
            if let seed = environment["STUDYBREAK_UI_TEST_ARCHIVE"],
               !FileManager.default.fileExists(atPath: store.fileURL.path) {
                try store.save(JSONDecoder().decode(StudyArchive.self, from: Data(seed.utf8)))
            }
            return store
        }
        #endif
        return try StudyStore.applicationStore()
    }

    private func didChangeSession(askNotificationPermission: Bool = false) {
        persist()
        updateScreenAwake()
        updateNotification(askPermission: askNotificationPermission)
    }

    private func persist() {
        guard storageAvailable, let store else { return }
        do {
            try store.save(archive)
            storageError = nil
        } catch {
            storageError = "データを保存できませんでした。端末の空き容量を確認し、アプリを閉じずに再試行してください。"
        }
    }

    private func updateScreenAwake() {
        UIApplication.shared.isIdleTimerDisabled = isForeground && settings.keepsScreenAwake
            && session.status == .running
    }

    /// Replace a single deadline on state changes, never on display refreshes.
    private func updateNotification(askPermission: Bool = false) {
        notificationTask?.cancel()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        let identifier = "studybreak.rest.\(UUID().uuidString)"
        notificationIdentifier = identifier
        let deadline = settings.notificationsOn ? session.restDeadline : nil
        let soundOn = settings.alarmOn
        let shouldAsk = askPermission && settings.notificationsOn
        notificationError = nil
        notificationTask = Task { [weak self, center] in
            var status = await center.notificationSettings().authorizationStatus
            if status == .notDetermined, shouldAsk {
                do {
                    _ = try await center.requestAuthorization(options: [.alert, .sound])
                    status = await center.notificationSettings().authorizationStatus
                } catch {
                    guard !Task.isCancelled else { return }
                    self?.notificationError = "通知の許可を確認できませんでした。設定から再確認してください。"
                }
            }
            guard !Task.isCancelled, let self, self.notificationIdentifier == identifier else { return }
            self.notificationStatus = status
            guard let deadline, status == .authorized || status == .provisional || status == .ephemeral else { return }
            let remaining = deadline.timeIntervalSinceNow
            guard remaining > 0 else { return }
            let content = UNMutableNotificationContent()
            content.title = "休憩終了"
            if soundOn { content.sound = .default }
            let request = UNNotificationRequest(identifier: identifier, content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(1, remaining), repeats: false))
            do {
                try await center.add(request)
                if Task.isCancelled || self.notificationIdentifier != identifier {
                    center.removePendingNotificationRequests(withIdentifiers: [identifier])
                }
            } catch {
                guard !Task.isCancelled else { return }
                self.notificationError = "休憩終了の通知を設定できませんでした。アプリ内のタイマーは利用できます。"
            }
        }
    }
}

private final class ForegroundNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        await MainActor.run {
            UIApplication.shared.applicationState == .active ? [] : [.banner, .sound]
        }
    }
}
