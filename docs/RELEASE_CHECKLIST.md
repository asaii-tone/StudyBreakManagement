# 2.0 リリース前の確認

この文書は準備手順です。AIによるアップロード・提出・公開は行っていません。

## ローカルで確認すること

- `swift test`、シミュレータ向けビルド、画面操作テストを実行する。
- iPhoneの小さい画面、iPadの縦・横、ダークモード、大きい文字、VoiceOverで主要操作を確認する。
- 実機で通知許可・拒否、ロック中の休憩終了、一時停止中の通知取消、休憩切り上げ時の通知取消を確認する。
- 実機で音・バイブレーション・消音・集中モードの挙動を確認する。シミュレータだけでは実機の音・振動を保証できない。
- 旧版をインストール済みのテスト端末に、同じBundle IDで上書きインストールし、合計・前回・各設定が引き継がれることを確認する。アプリを先に削除するとデータ移行を検証できない。
- 学習中・休憩中・一時停止中にアプリを終了して開き直し、状態が復元されることを確認する。
- 画面を閉じている間の学習計測がオン・オフの両方で、期待した時間になることを確認する。

## ユーザーがApp Store Connectで確認すること

- 既存のアプリ（ID: `1549875841`）を管理する権限とApple Developer Programの有効状態。
- 既存Bundle IDと署名チームの一致。プロジェクトのチームIDは元の `BD3TX55FX2` を保持している。
- バージョン `2.0.0` とビルド `2` が、既存の提出済み番号に対して使用できること。
- 対応OSをiOS 17以降へ変更すること。旧OSの利用者に対する扱いを確認する。
- 年齢制限の質問票、App Privacy、サポートURL、公開されたプライバシーポリシーURLを更新する。
- アプリは広告・解析・外部送信を行わない。App Privacyは最終的な実装・追加SDKを確認して回答する。
- アプリ内のプライバシー説明だけでは公開URLの代わりにならない。公開済みのポリシーに現行仕様を反映する。
- iPhone・iPadのスクリーンショット、説明、キーワード、更新内容を登録する。

## ユーザーが行う提出作業

1. Xcodeで `StudyBreakManagement/StudyBreakManagement.xcodeproj` を開く。
2. Signing & Capabilitiesで、既存アプリの正しいチームとBundle IDを確認する。
3. 実機で上記の確認を完了する。
4. XcodeのProduct > Archiveでアーカイブを作成し、Organizerから検証・アップロードする。
5. 必要に応じてTestFlightで検証する。
6. App Store Connectの既存アプリに新しいバージョンを作成し、ビルドと掲載情報を選び、審査へ提出する。
7. 承認後にユーザーがリリースする。

## 参照

- [Apple: 新しいバージョンの作成](https://developer.apple.com/help/app-store-connect/update-your-app/create-a-new-version)
- [Apple: 提出とSDK要件](https://developer.apple.com/app-store/submitting/)
- [Apple: Required Reason APIの申告](https://developer.apple.com/documentation/technotes/tn3183-adding-required-reason-api-entries-to-your-privacy-manifest)
- [Apple: ローカル通知の予約](https://developer.apple.com/documentation/usernotifications/scheduling-a-notification-locally-from-your-app)
