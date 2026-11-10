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
                    PickerView()
                } label: {
                    LabeledContent("休憩時間", value: StudyTimeText.duration(manager.settings.restDuration))
                }
                .accessibilityIdentifier("restDurationSettings")
            } footer: { Text("変更した時間は、次の休憩から使われます。") }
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
            } header: { Text("通知") } footer: {
                Text("画面を閉じていても休憩終了を通知します。通知の表示・音・振動は、iOSの設定や集中モードの影響を受けます。")
            }
            Section {
                Toggle("アプリ内の通知音", isOn: manager.binding(for: \.alarmOn))
                NavigationLink {
                    SoundListView()
                } label: { LabeledContent("アプリ内の音", value: manager.settings.soundName) }
                Toggle("アプリ内の振動", isOn: manager.binding(for: \.vibrationOn))
            } header: { Text("音と振動") } footer: {
                Text("選択した音と振動はアプリを開いているときに使います。画面を閉じているときの通知音はiOS標準の音です。通知音をオフにすると、画面を閉じているときも無音で通知します。")
            }
            Section {
                Toggle("画面を閉じている間も学習を計測", isOn: manager.binding(for: \.countsStudyInBackground))
                    .accessibilityIdentifier("backgroundStudyToggle")
                Toggle("計測中は画面をスリープさせない", isOn: manager.binding(for: \.keepsScreenAwake))
                Toggle("休憩の進捗を表示", isOn: manager.binding(for: \.progressBarOn))
            } header: { Text("計測と表示") } footer: {
                Text("画面を閉じている間の学習計測をオフにしても、休憩タイマーは進みます。一時停止中の時間は計測しません。")
            }
            Section("このアプリについて") {
                NavigationLink("プライバシー", destination: PrivacyView())
                LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0.0")
            }
        }
        .disabled(!manager.storageAvailable)
        .navigationTitle("設定")
        .task { manager.refreshNotificationStatus() }
    }
}
