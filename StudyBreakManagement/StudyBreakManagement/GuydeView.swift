import SwiftUI

struct GuydeView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Image(systemName: "leaf.fill").font(.largeTitle).foregroundStyle(.teal)
                    Text("まずは1秒から。休憩も大切に。")
                        .font(.title3.bold())
                    Text("学習を始めるハードルを下げて、自分のペースで続けるためのタイマーです。")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(.vertical, 12)
            }
            Section("使い方") {
                NavigationLink("はじめの3ステップ", destination: EasyUseGuydeView())
                NavigationLink("計測と記録について", destination: UseGuydeView())
            }
            Section("このアプリについて") {
                NavigationLink("休憩から、また一歩", destination: ColumnView())
                NavigationLink("製作者について", destination: MyProfile())
                NavigationLink("プライバシー", destination: PrivacyView())
            }
        }
        .navigationTitle("ガイド")
    }
}

struct GuideArticle: View {
    let title: String
    let sections: [(String, String)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                ForEach(sections.indices, id: \.self) { index in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(sections[index].0).font(.title3.bold())
                        Text(sections[index].1).lineSpacing(6)
                            .foregroundStyle(.secondary).textSelection(.enabled)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxWidth: 640).padding(24).frame(maxWidth: .infinity)
        }
        .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
}

struct PrivacyView: View {
    var body: some View {
        GuideArticle(title: "プライバシー", sections: [
            ("データは端末の中に", "学習時間、学習記録、設定を端末内に保存します。本アプリからこれらの情報を外部のサーバーに送信することはありません。広告やアクセス解析、トラッキング用のSDKは使用していません。"),
            ("通知の許可", "休憩終了をお知らせするために通知の許可を求めます。通知は端末上で予約します。通知を許可しなくてもアプリ内の計測は利用できます。許可はiOSの設定から変更できます。"),
            ("記録の削除とバックアップ", "「記録」画面で学習記録を削除できます。iOSのバックアップが有効な場合は、設定に従ってアプリのデータもバックアップされることがあります。"),
            ("以前のバージョンからの引き継ぎ", "以前の合計時間、前回の学習時間、休憩時間、音や表示の設定を引き継ぎます。日付別の学習記録はバージョン2.0から保存します。")
        ])
    }
}
