import SwiftUI

struct PrivacyView: View {
    var body: some View {
        List {
            Section("データの保存") {
                Text("作業時間、記録、設定は端末内に保存します。外部サーバーへの送信、広告、アクセス解析、トラッキングは行いません。")
            }
            .studyListRow()
            Section("通知") {
                Text("休憩終了の通知は端末上で予約します。通知の許可はiOSの設定から変更できます。")
            }
            .studyListRow()
            Section("削除とバックアップ") {
                Text("記録は「記録」画面から削除できます。iOSの設定に従って、アプリのデータがバックアップされる場合があります。")
            }
            .studyListRow()
        }
        .studyListBackground()
        .navigationTitle("プライバシー")
        .navigationBarTitleDisplayMode(.inline)
    }
}
