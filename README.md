# ソフトボール成績管理アプリ

ソフトボールチームの試合記録を管理する Flutter (Android) アプリです。
試合ごとに選手の打席結果を手動入力し、選手ごとの打撃成績(打率・出塁率・長打率・OPS など)を自動集計します。

## 主な機能

- メール/パスワードによるログイン(家族で同じアカウントを共有して同じチームデータを閲覧・編集)
- 選手の登録・編集・削除
- 試合の登録・編集・削除(日付・対戦相手・場所・スコア・メモ)
- 打席結果の入力(イニング・結果・打点・得点・盗塁・打球種類・打球位置)
- 打球位置はフィールド図をタップして記録(正規化座標で保存、将来のヒートマップ拡張に対応)
- チーム全員の成績一覧(列タップで並べ替え)
- 選手別の詳細成績とフィールド図上の打球傾向表示(安打/アウトのフィルタ付き)

## 技術構成

| 項目 | 採用技術 |
|---|---|
| フレームワーク | Flutter (Material 3) |
| 状態管理 | flutter_riverpod |
| 画面遷移 | go_router |
| 認証 | Firebase Authentication(メール/パスワード) |
| データベース | Cloud Firestore |

## セットアップ手順(初回のみ)

アプリを動かすには Firebase プロジェクトの設定が必要です。

### 1. Firebase プロジェクトの作成

1. [Firebase コンソール](https://console.firebase.google.com/) を開く
2. 「プロジェクトを追加」からプロジェクトを作成(名前は任意。例: `softball-stats`)
3. Google アナリティクスは無効で構いません

### 2. FlutterFire CLI で設定を生成

このプロジェクトのルートで以下を実行します:

```
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```

- `flutterfire configure` で作成した Firebase プロジェクトを選び、プラットフォームは **android** を選択
- `lib/firebase_options.dart`(プレースホルダ)が実際の設定で上書きされます

> `flutterfire` コマンドが見つからない場合は、`%LOCALAPPDATA%\Pub\Cache\bin` を PATH に追加してください。

### 3. Authentication の有効化

Firebase コンソール → 構築 → Authentication → 「始める」→
ログイン方法で **メール/パスワード** を有効化します。

### 4. Firestore Database の作成

1. Firebase コンソール → 構築 → Firestore Database → 「データベースを作成」
2. ロケーションは `asia-northeast1`(東京)推奨、**本番環境モード** で作成
3. 「ルール」タブに、このリポジトリの [firestore.rules](firestore.rules) の内容を貼り付けて公開

### 5. 実行

```
flutter run
```

## 家族でデータを共有するには

MVP では共有アカウント方式です。**同じメールアドレスとパスワードでログイン**すれば、
家族の誰でも同じチームのデータを閲覧・編集できます。

データモデルはチームの `memberUids` 配列でメンバーを管理しているため、
将来は個別アカウント + 共有コード方式(配列に uid を追加)へ拡張できます。

## 成績計算の定義

公式記録に準拠しています。

- 打数 = 打席 −(四球 + 死球 + 犠打 + 犠飛)
- 打率 = 安打 ÷ 打数
- 出塁率 = (安打 + 四球 + 死球)÷(打数 + 四球 + 死球 + 犠飛)
- 長打率 = 塁打 ÷ 打数
- OPS = 出塁率 + 長打率
- 失策・野選・併殺打は打数に含まれます(安打にはなりません)

## Firestore データ構造

```
users/{uid}                 … teamId への参照
teams/{teamId}              … チーム名、memberUids
teams/{teamId}/players/{id} … 選手(名前・背番号)
teams/{teamId}/games/{id}   … 試合(日付・相手・場所・スコア・メモ)
teams/{teamId}/atBats/{id}  … 打席記録(gameId / playerId / イニング / 結果 /
                               打点 / 得点 / 盗塁 / 打球種類 / 打球位置 ballX, ballY)
```

打球位置 `ballX`, `ballY` はフィールド図上の正規化座標(0.0〜1.0)です。

## テスト

```
flutter test
```

成績計算ロジック(打率・出塁率・長打率・OPS・打数の扱いなど)のユニットテストが含まれています。
