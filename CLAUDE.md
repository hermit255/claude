# CLAUDE.md

このリポジトリは docker compose で構成する開発環境です。以下のルールは、どの作業を依頼されたときも必ず守ってください。

## 実行環境のルール（最優先）

1. **ミドルウェアとアプリはすべて `compose.yaml` で構成する。**
   DB・キャッシュ・キュー・アプリランタイムなどを、ホストに直接インストールしてはいけません。
2. **ホストで実行してよいのは次のコマンドだけ。**
   - `docker` / `docker compose`
   - 参照やファイル操作のための OS コマンド：`cat` `ls` `cd` `grep` `find` `head` `tail` `mkdir` `cp` `mv` `rm` など
   - `git` / `gh`
3. **それ以外の作業はすべてコンテナ内で行う。**
   パッケージのインストール、アプリの init（scaffold）、ビルドスクリプト、テスト、lint、マイグレーション、REPL などが対象です。
   - 常駐しているサービスで実行する場合：`docker compose exec <service> <cmd>`
   - 使い捨てで実行する場合：`docker compose run --rm <service> <cmd>`
   - `compose.yaml` がまだない初回の init：`docker run --rm -v "$PWD":/work -w /work <image> <cmd>`
4. **必要なツールがコンテナにない場合は、Dockerfile または `compose.yaml` に追加する。**
   ホストにインストールして回避してはいけません。追加したら `docker compose build` してから使ってください。
5. **ホストのランタイムがなくても動くことを前提にする。**
   ホストに node / python / php などが入っていても、使ってはいけません。

ホストで禁止コマンドを実行しようとすると、`.claude/hooks/host-guard.sh` がブロックします。ブロックされたら、迂回策は探さずに、コンテナ経由のコマンドに書き換えて実行し直してください。

**理由**：ホスト PC の環境差（OS、ランタイムのバージョン、グローバルにインストールされたパッケージ）に依存させず、`git clone` と `docker compose up` だけで誰でも同じ環境を再現できるようにするためです。

## compose の規約

- ファイル名は `compose.yaml`。ローカル専用の上書き設定は `compose.override.yaml` に書き、`.gitignore` に入れる。
- ソースコードは bind mount（例：`./app:/app`）でコンテナに渡す。ファイルの編集はホスト側で行ってよい。
- 依存物のディレクトリ（`node_modules`、`vendor`、`.venv` など）は named volume にして、ホストと共有しない。
- コンテナが生成するファイルの所有者がホストのユーザーと一致するように、アプリ系サービスには `user: "${UID:-1000}:${GID:-1000}"` を指定する。
- イメージのタグは `latest` を避け、メジャーバージョン以上まで固定する（例：`postgres:17`、`node:22-slim`）。
- 秘密情報は `.env`（git 管理外）に置き、`.env.example` をコミットする。
- DB など依存されるサービスには `healthcheck` を書き、依存する側は `depends_on: { condition: service_healthy }` で待つ。

## 作業の完了条件

- 変更後のテストや動作確認も、コンテナ内で実行して結果を確認する。
- `compose.yaml` のサービス・ポート、`.env.example` のキー、セットアップ手順、よく使うコマンドのどれかを変えたら、`update-readme` スキルに従って README.md を更新する。README はルートの1つだけにし、clone したばかりの人に向けて書く。
- ユーザーから見える機能を追加・変更・削除したら、`update-user-guide` スキルに従って `docs/user-guide.md` を更新する。内部だけの変更では更新しない。
