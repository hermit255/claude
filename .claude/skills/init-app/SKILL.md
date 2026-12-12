---
name: init-app
description: 新しいアプリケーション（Node/Python/PHP/Go 等）をこのリポジトリに作成・初期化するときの手順。ホストにランタイムを入れずに、コンテナ内で scaffold する。「アプリを作って」「〇〇プロジェクトを init して」と依頼されたときに使う。
---

# アプリ初期化の手順

ホストの node / python / php などは使わない。scaffold もコンテナ内で行う。

1. **ディレクトリを用意する**
   `mkdir -p app`

2. **使い捨てコンテナで scaffold する**
   `compose.yaml` にまだアプリのサービスがない段階では、`docker run` を使う。
   生成されるファイルの所有者をホストのユーザーに合わせるため、`--user` を必ず付ける。
   ```
   docker run --rm --user "$(id -u):$(id -g)" -v "$PWD/app":/app -w /app node:22-slim npx --yes create-vite@latest . --template react-ts
   docker run --rm --user "$(id -u):$(id -g)" -v "$PWD/app":/app -w /app composer:2 create-project laravel/laravel .
   docker run --rm --user "$(id -u):$(id -g)" -v "$PWD/app":/app -w /app -e HOME=/tmp ghcr.io/astral-sh/uv:python3.13-bookworm-slim uv init .
   ```
   キャッシュディレクトリへの書き込みでエラーになる場合は、`-e HOME=/tmp` を付ける。

3. **Dockerfile とサービスを追加する**
   - `app/Dockerfile`（開発用）を作り、ランタイムと必要な OS パッケージを入れる。
   - `compose.yaml` に app サービスを追加する：`build: ./app`、`volumes: ["./app:/app", "app_deps:/app/node_modules"]`、`user: "${UID:-1000}:${GID:-1000}"`、`working_dir: /app`。

4. **依存をインストールして起動を確認する**
   ```
   docker compose build app
   docker compose run --rm app npm install      # pip / composer なども同様にコンテナ内で実行する
   docker compose up -d
   docker compose logs app --tail 50
   ```

5. **テストが動くことを確認する**
   `docker compose run --rm app <テストコマンド>`

6. **README.md を更新する**
   `update-readme` スキルに従って、ルートの README.md を更新する。scaffold で作られた `app/README.md` は、必要な内容をルートの README に移してから削除する。
