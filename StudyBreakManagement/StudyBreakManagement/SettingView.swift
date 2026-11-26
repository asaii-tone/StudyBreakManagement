import SwiftUI
import UserNotifications

struct SettingView: View {
    @EnvironmentObject private var manager: TimeManager
    @Environment(\.openURL) private var openURL

    private var permissionText: String {
        switch manager.notificationStatus {
        case .authorized: return "許可済み"
        case .provisional, .ephemeral: return "制限付きで許可"
        case .denied: return "許可されていません"
        case .notDetermined: return "未設定"
        @unknown default: return "確認できません"
        }
    }

    var body: some View {
        Form {
            Section {
                NavigationLink {
                    PickerView(mode: .study)
                } label: {
                    LabeledContent {
                        Text(StudyTimeText.duration(manager.settings.workDuration)).monospacedDigit()
                    } label: {
                        Label("作業時間の目安", systemImage: "pencil")
                    }
                }
                .accessibilityIdentifier("workDurationSettings")
                NavigationLink {
                    PickerView(mode: .rest)
                } label: {
                    LabeledContent {
                        Text(StudyTimeText.duration(manager.settings.restDuration)).monospacedDigit()
                    } label: {
                        Label("休憩時間", systemImage: "cup.and.saucer")
                    }
                }
                .accessibilityIdentifier("restDurationSettings")
            }
            .studyListRow()
            Section {
                Toggle("休憩終了の通知", isOn: manager.binding(for: \.notificationsOn))
                    .accessibilityIdentifier("notificationsToggle")
                LabeledContent("iOSの通知許可", value: permissionText)
                if manager.notificationStatus == .notDetermined {
                    Button("通知を許可する", action: manager.requestNotificationPermission)
                        .disabled(!manager.settings.notificationsOn)
                } else {
                    Button("iOSの通知設定を開く") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
            } header: { Text("通知") }
            .studyListRow()
            Section {
                Toggle("アプリ内の通知音", isOn: manager.binding(for: \.alarmOn))
                NavigationLink {
                    SoundListView()
                } label: { LabeledContent("アプリ内の音", value: manager.settings.soundName) }
                Toggle("アプリ内の振動", isOn: manager.binding(for: \.vibrationOn))
            } header: { Text("音と振動") }
            .studyListRow()
            Section {
                Toggle("バックグラウンドで作業を計測", isOn: manager.binding(for: \.countsStudyInBackground))
                    .accessibilityIdentifier("backgroundStudyToggle")
                Toggle("画面のスリープを防ぐ", isOn: manager.binding(for: \.keepsScreenAwake))
                Toggle("休憩の進捗を表示", isOn: manager.binding(for: \.progressBarOn))
            } header: { Text("計測と表示") }
            .studyListRow()
            Section("このアプリについて") {
                NavigationLink("プライバシー", destination: PrivacyView())
                LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0.0")
            }
            .studyListRow()
        }
        .studyListBackground()
        .disabled(!manager.storageAvailable)
        .navigationTitle("設定")
        .task { manager.refreshNotificationStatus() }
    }
}
