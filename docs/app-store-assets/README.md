# App Store 掲載素材

## ヘッダと検索結果

「10分休憩」から「作業に戻る」「終了して記録」へ進み、月別グラフと選んだ日の作業を振り返る流れを紹介します。Releaseビルドを操作した実画面を使った無音のループ動画です。

| App Store Connectの登録先 | 動画 | 解像度 | 長さ | ポスター |
| --- | --- | --- | --- | --- |
| ヘッダ | [MP4](ja-JP/creative/studybreak-header-3840x1646.mp4) | 3840 × 1646 | 17.2秒 | [PNG](ja-JP/creative/studybreak-header-poster.png) |
| 検索結果 | [MP4](ja-JP/creative/studybreak-search-2880x1920.mp4) | 2880 × 1920 | 約12.1秒 | [PNG](ja-JP/creative/studybreak-search-poster.png) |

どちらもH.264、30 fpsです。App Store Connectの「プロダクトページ情報 → ヘッダと検索結果」の該当タブに登録します。動画の冒頭フレームを選ぶと「10分休憩」と `00:10:00` がポスターにも表示されます。 [クリエイティブアセット仕様](https://developer.apple.com/jp/help/app-store-connect/reference/app-information/creative-assets-specifications/) · [Appleの登録手順](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-your-app-store-assets/)

見出しと説明は左端、文字の基準線、行間を全カットで揃えました。操作画面の外枠も同じ位置と大きさで揃え、文字と画面をAppleのセーフエリア内に収めています。作業への復帰と保存は、押すボタンが見えている場面から結果へ切り替えています。 [W3Cの日本語組版処理の要件](https://www.w3.org/TR/jlreq/) · [Appleの掲載素材ガイド](https://developer.apple.com/jp/app-store/asset-best-practices/)

## スクリーンショット

2026年11月26日にバージョン 2.0.0（2）のReleaseビルドで撮影した、日本語・縦向きの実画面です。作業の目安50分、休憩10分の設定と撮影用の記録を使用しています。ファイルは透過なしの8ビットRGB PNGです。

**「Dynamic Island搭載iPhone（中型ディスプレイ）」には、`ja-JP/iphone/` の1206 × 2622を登録します。** アップロード画面に表示される縦向きの許容寸法は1206 × 2622または1179 × 2556です。 [Appleのスクリーンショット仕様](https://developer.apple.com/jp/help/app-store-connect/reference/app-information/screenshot-specifications/)

| 掲載順 | 画面 | iPhone中型（1206 × 2622） | iPad 13インチ（2064 × 2752） |
| --- | --- | --- | --- |
| 1 | 作業の計測と小さな砂時計 | [PNG](ja-JP/iphone/01-work.png) | [PNG](ja-JP/ipad/01-work.png) |
| 2 | 10分休憩のカウントダウン | [PNG](ja-JP/iphone/02-break.png) | [PNG](ja-JP/ipad/02-break.png) |
| 3 | 月別グラフと最近の記録 | [PNG](ja-JP/iphone/03-records.png) | [PNG](ja-JP/ipad/03-records.png) |
| 4 | 日別グラフと月の記録 | [PNG](ja-JP/iphone/04-month.png) | [PNG](ja-JP/ipad/04-month.png) |
| 5 | 作業・休憩時間と通知の設定 | [PNG](ja-JP/iphone/05-settings.png) | [PNG](ja-JP/ipad/05-settings.png) |
| 6 | 作業時間の目安達成と休憩の案内 | [PNG](ja-JP/iphone/06-complete.png) | [PNG](ja-JP/ipad/06-complete.png) |

表の画像はiPhone 18 ProとiPad Pro 13インチ（M5）で撮影しました。大型枠用の画像も6枚ずつあります。

- Dynamic Island搭載iPhone・大型（1320 × 2868、iPhone 18 Pro Max） [画像フォルダ](ja-JP/iphone-dynamic-island-large/)
- Face ID搭載iPhone・大型（1284 × 2778、iPhone 14 Plus） [画像フォルダ](ja-JP/iphone-face-id-large/)

## 縦型アプリプレビュー

10分休憩の開始から、作業への復帰、保存完了、グラフでの日付選択までを収録しています。iPhoneは約25秒、iPadは約26秒です。H.264、30 fps、無音のAACステレオのMP4です。

- [iPhone 用 MP4（886 × 1920）](ja-JP/iphone/app-preview.mp4)
- [iPad 用 MP4（1200 × 1600）](ja-JP/ipad/app-preview.mp4)

iPhone用の886 × 1920は、今回の中型枠とDynamic Island搭載・Face ID搭載の大型枠に対応します。 [Appleのアプリプレビュー仕様](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/)

## 10分休憩のモチーフ

「50分勉強して10分休む」配分は、学校の授業と休み時間を自習に応用する一例として紹介されています。アプリの動画では50分を作業の目安として示し、10分休憩の開始を見せます。 [篠山鳳鳴高校の探究資料](https://www.mext.go.jp/content/20240531-mxt_koukou02-000035680_78.pdf)

短い休憩に関する22の研究サンプルをまとめたメタ分析では、疲労感の軽減と活力に小さな効果が見られました。作業成績への効果は課題によって差がありました。素材の文言は時間の区切り方と、アプリが休憩終了を知らせる機能を伝えています。 [Albulescuほかのメタ分析](https://doi.org/10.1371/journal.pone.0272460)
