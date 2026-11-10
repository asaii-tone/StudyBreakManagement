# StudyBreakManagement 2.0

学習した時間を測り、休憩終了を知らせるiPhone・iPad向けアプリです。
「学習を始める → 休憩する → 学習を再開 → 終了して記録」の流れで、学習と休憩を切り替えます。

## 開発環境

- Xcode 27 / Swift 6
- iOS・iPadOS 17.0以降
- 外部SDK・外部パッケージの依存なし
- Bundle ID: `com.gmail.sing.poem.lovelove.StudyBreakManagement`（既存アプリを継続）
- バージョン `2.0.0` / ビルド `2`。提出前にApp Store Connect上の番号と照合してください。

Xcodeでは `StudyBreakManagement/StudyBreakManagement.xcodeproj` を開き、共有スキーム `StudyBreakManagement` を選びます。

[画面プレビュー](docs/preview/README.md) / [ローカル検証結果](docs/VALIDATION.md)

## 2.0の変更

- SwiftUIのAppライフサイクル、標準タブ、NavigationStackへ移行。
- 表示更新の回数に依存せず、保存した開始日時と経過時間から計測。
- 学習・休憩の一時停止、休憩の切り上げ、画面を閉じている間の計測切り替えに対応。
- 休憩終了後は学習を一時停止し、ユーザーが再開するまで学習時間に加算しない。
- アプリの再起動後に進行中の計測を復元。
- 休憩開始・再開時に終了通知を予約し、一時停止・切り上げ・終了時に取り消し。
- 合計時間・前回の学習時間に加え、2.0以降の学習日・学習時間・休憩回数を保存。画面には最近30件を表示。
- 画面サイズに追従するレイアウト、Dynamic Type、VoiceOver、ダークモードに対応。
- 不要なバックグラウンドaudioモードを削除し、PrivacyInfo.xcprivacyを追加。

## データの保存と移行

旧版のUserDefaultsから、`studyTime`（前回・合計・休憩設定）、`maxValue`、
`isAlarmOn`、`isVibrationOn`、`isProgressBarOn`、`isBackgroundActionOn`、`soundID`を読み込みます。
旧版に日付情報はないため、過去の日付別記録は生成しません。

新しい保存先はアプリのApplication Support内 `StudyBreakManagement/state-v2.json` です。
JSONをatomicに書き込み、新しいファイルがある場合は旧データを再移行しません。
旧UserDefaultsは変更しません。読み取りエラー時は既存ファイルを上書きせず、画面でエラーを知らせます。
書き込みエラー時は画面から再試行できます。

日時を手動変更すると、開始日時との差で計算する計測に影響します。
画面を閉じている間の学習計測がオフのときは、バックグラウンド移行から復帰までを除外します。
休憩時間の設定変更は、次に開始する休憩から反映します。

選択したシステム音・振動はフォアグラウンドで使用します。
バックグラウンド通知にはiOS標準の通知音を使用し、表示や振動はiOSの設定に従います。
通知音をオフにすると、予約する通知にも音を付けません。集中モード等による通知の制御は回避しません。

## ローカル検証

計測・移行・保存のテストはMacだけで実行できます。

```sh
swift test
```

シミュレータ向けビルド:

```sh
xcodebuild \
  -project StudyBreakManagement/StudyBreakManagement.xcodeproj \
  -scheme StudyBreakManagement \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/studybreak-derived \
  CODE_SIGNING_ALLOWED=NO build
```

画面操作のテストはXcodeのProduct > Test、またはインストール済みシミュレータを指定して実行します。

```sh
xcodebuild \
  -project StudyBreakManagement/StudyBreakManagement.xcodeproj \
  -scheme StudyBreakManagement \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -derivedDataPath /tmp/studybreak-derived \
  -resultBundlePath /tmp/studybreak-uitests.xcresult \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO test
```

UIテストは専用のシミュレータで実行してください。学習記録と休憩時間、通知設定をテスト用に変更します。
テスト結果バンドルには各画面のスクリーンショットも含まれます。

## ソース構成

- `Core/StudySession.swift`: 計測と状態遷移。UIや通知に依存しない。
- `Core/StudyArchive.swift`: 記録、設定、旧データの移行。
- `Core/StudyStore.swift`: 保存・読み取り・保存データの検証。
- `TimeManager.swift`: 画面、ライフサイクル、通知、保存の接続。メインアクターで操作。
- `MainView.swift`、`ResultView.swift`、`SettingView.swift`: 学習、記録、設定の画面。
- `Tests/StudyBreakCoreTests`: 経過時間・移行・保存の回帰テスト。
- `UITests`: 学習、一時停止、タブ移動、再起動、設定、休憩、記録の操作テスト。

## 提出準備

[リリース確認事項](docs/RELEASE_CHECKLIST.md) と [ストア掲載文案](docs/APP_STORE_JA.md) を参照してください。
提出・TestFlightへのアップロード・公開・公開URLの更新はユーザーが行います。

既存の掲載先: [休憩時間通知タイマー](https://apps.apple.com/jp/app/id1549875841)
