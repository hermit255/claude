# <プロジェクト名>
https://github.com/hermit255/claude は個人開発を行う際の環境構築やドキュメント更新のclaudeルールを定義したリポジトリです。

cloneするよりも、zipコピーして部分的に利用することを推奨します。

<何のためのリポジトリかを 1〜3 行で書く>


## 前提

- Docker / Docker Compose v2
- ホストに Node / Python / PHP などのランタイムは不要

## セットアップ

```sh
git clone <url>
cd <dir>
cp .env.example .env
docker compose up -d
```

<起動を確認する方法を書く（例：http://localhost:3000 を開く）>

## サービス一覧

| サービス | イメージ | ホストのポート | 用途 |
|---|---|---|---|

## 環境変数

`.env.example` を `.env` にコピーして使う。

| キー | 既定値 | 説明 |
|---|---|---|

## よく使うコマンド

```sh
docker compose run --rm <service> <テストコマンド>   # テスト
docker compose logs -f <service>                    # ログを見る
docker compose down                                 # 停止
```

## トラブルシュート

<clone したばかりの人がつまずきやすい点だけを書く>
