<p align="center">
  <img src="docs/icon.png" width="120" alt="アプリアイコン（給料袋を抱えて眠る黒猫）">
</p>

<h1 align="center">にゃんきん</h1>

<p align="center">
  カレンダーに「出た日」をつけるだけで、次の給料日にいくら入るかがわかる<br>
  給料管理の iPhone アプリ（リポジトリ名：KintaiApp）
</p>

<p align="center">
  <a href="https://github.com/takatoseki0107/KintaiApp/actions/workflows/ci.yml"><img src="https://github.com/takatoseki0107/KintaiApp/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/iOS-17%2B-black" alt="iOS 17+">
  <img src="https://img.shields.io/badge/Swift-5-F05138" alt="Swift 5">
  <img src="https://img.shields.io/badge/SwiftUI-SwiftData-F3D77D" alt="SwiftUI / SwiftData">
</p>

<p align="center">
  <img src="docs/screenshots/home.png" width="19%" alt="ホーム">
  <img src="docs/screenshots/calendar.png" width="19%" alt="カレンダー">
  <img src="docs/screenshots/analysis.png" width="19%" alt="分析">
  <img src="docs/screenshots/goal.png" width="19%" alt="目標">
  <img src="docs/screenshots/settings.png" width="19%" alt="設定">
</p>
<p align="center"><sub>ホーム ／ カレンダー ／ 分析 ／ 目標 ／ 設定（サンプルデータ表示中）</sub></p>

---

## どんなアプリ？

休みが不定期な人や日給や月給で働く人のための給料管理アプリです。

シフト表を先に作るのではなく、**働いた日をカレンダーにつけていく**だけで、

- 今月働いた分が、来月の給料日にいくらになりそうか
- 次の給料日まであと何日で、その日にいくら入るか
- 月ごとの収入がどう変わってきたか

がすぐにわかります。給料日には黒猫と紙吹雪がお祝いしてくれます。

> **すぐに試せます**：設定の「サンプルデータで試す」を押すと、5か月分の勤務と貯金目標が入った状態で一通りの画面を見られます（あとからサンプルだけ消せます）。

## 主な機能

| 画面 | できること |
| --- | --- |
| 起動画面 | 黒の背景に「にゃんきん」の名前が猫耳つきでふわっと出て、1.6 秒でホームへ（タップで飛ばせる） |
| ホーム | 来月の給料見込み（額面）と支給予定日、月収目標の達成率、次の給料日までの日数とその日に入る額、最近の勤務 |
| カレンダー | 日付をタップして勤務を記録（勤務先・区分・時間・休憩・日給）。日給は設定の金額が初期値で、その日だけ変えることもできる。同じ日に複数件も追加できる |
| 分析 | 6か月分の収入グラフ。棒をタップすると、その月の内訳（区分別・交通費・手取り概算）を表示 |
| 目標 | 貯金目標に向かって黒猫が走る進捗バー。0円のときは座って待ち、達成するとトロフィーに乗る |
| 給料日 | 給料日にお祝いカードと紙吹雪。設定すれば当日の朝に通知も届く |
| 設定 | 勤務先ごとの給与形態（日給・時給・月給）、区分ごとの単価、手当・交通費・賞与・控除率、テーマカラー、CSV 書き出し |

## 技術スタック

| 分野 | 使っているもの |
| --- | --- |
| UI | SwiftUI（iOS 17+）、Observation |
| データ | SwiftData（端末内に保存。サーバーには送らない） |
| グラフ | Swift Charts |
| 通知 | UserNotifications（給料日の朝に予約） |
| テスト | XCTest（給与計算・給料日・日付処理・サンプルデータ） |
| CI | GitHub Actions（プルリクエストごとにシミュレーターでビルド＆テスト） |

## 設計のポイント

- **給与計算を UI から切り離す**
  計算は `PayrollCalculator`（SwiftData にも SwiftUI にも依存しない純粋な関数）に集め、画面側は結果を表示するだけにしています。深夜手当・残業・日付をまたぐ勤務などのルールをテストで固めやすくするためです。
- **「出た日をつける」に合わせて機能を削る**
  打刻、繰り返し登録、プロフィールなど、一度作った機能も「この使い方に本当に必要か」で見直して削除しています。経緯はプルリクエストの履歴に残しています。
- **データは端末の中だけ**
  給料という個人的なデータなので、アカウント登録やサーバーは持たず SwiftData で端末内に保存しています。
- **サンプルデータは目印つき**
  「サンプルデータで試す」で入れたデータには `isSample` の目印を付け、消すときは目印の付いたものだけを削除します。自分で入れたデータは消えないことをテストで確認しています。
- **見た目へのこだわり**
  黒 × アイボリー × バターイエローの配色、波線のヘッダー、浮き上がるタブバー。黒猫は場面ごとに画像を描き分け（覗く・歩く 9 コマ・座る・トロフィーに乗る）、歩く猫はパラパラ漫画のように切り替えて動かしています。

## テストと CI

```
KintaiAppTests/
├─ PayrollCalculatorTests.swift   給与計算（日給・時給・深夜・残業・日付またぎ・月給）、給料日、日付処理
├─ DemoDataTests.swift            サンプルデータの追加・重複防止・削除時に自分のデータが残ること
└─ ShiftUnitPayTests.swift        設定の単価を変えても記録済みの勤務の金額が変わらないこと
```

`main` への push とすべてのプルリクエストで、GitHub Actions が iPhone シミュレーター上でビルドとテストを実行します（[`.github/workflows/ci.yml`](.github/workflows/ci.yml)）。失敗したときは、エラーの行がプルリクエストの画面に表示されます。

## 動かし方

1. Xcode 16 以降で `KintaiApp.xcodeproj` を開く
2. iPhone シミュレーターを選んで ⌘R で実行（テストは ⌘U）
3. 実機で動かす場合は「Signing & Capabilities」で自分の Team を選ぶ

初回はデータが空の状態で始まります。ホームの「勤務先を登録する」から始めるか、「サンプルデータで試してみる」を押してください。

## フォルダ構成

```
KintaiApp/
├─ App/            起動・ルート画面・タブ遷移（AppRouter）
├─ Models/         SwiftData モデル（Workplace / ShiftCategory / Shift / Bonus / SavingGoal）
├─ Logic/          給与計算（PayrollCalculator）、月ごとの集計、給料日、日付処理
├─ Services/       給料日の通知、CSV 書き出し、サンプルデータ
├─ Theme/          カラーパレット・テーマ
├─ Components/     波線ヘッダー、カスタムタブバー、黒猫、カードなどの共通部品
└─ Features/       各画面（Onboarding / Home / Shift / Analysis / Settings）
```

## 計算ルール

ルールはすべて `PayrollCalculator.swift` に集めているので、変更しやすくしてあります。

- **日給**：勤務 1 回ごとに、その勤務の単価を加算
- **勤務ごとの単価**：記録するときの初期値は設定の単価。勤務ごとに書き換えられ、あとで設定の単価を変えても記録済みの勤務の金額は変わらない（昇給しても過去の収入がずれない）
- **時給**：実働時間（拘束時間 − 休憩）× 時給。1 円未満は四捨五入
- **深夜手当**：時給の勤務先で 22:00〜翌 5:00 の実働に割増（既定 25%）
- **残業手当**：時給の勤務先で 1 日 8 時間を超えた分に割増（既定 25%）
- **月給**：月ごとに固定で計上（日割り・欠勤控除は未対応）
- **日付をまたぐ勤務**：終了時刻 ≦ 開始時刻なら翌日終了。勤務を**始めた日**の月に入れる
- **交通費**：非課税の実費として、額面とは分けて表示
- **支払月**：月末締め・翌月払い（1 日〜月末の勤務分が翌月の給料日に支払われる）
- **手取り概算**：控除率（既定 20%）による概算。正確な税額計算は未対応
