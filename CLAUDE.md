# CLAUDE.md

このリポジトリは docker compose で構成する開発環境です。以下のルールは、どの作業を依頼されたときも必ず守ってください。

## 実行環境のルール（最優先）

1. **ミドルウェアとアプリはすべて `compose.yaml` で構成する。**
   DB・キャッシュ・キュー・アプリランタイムなどを、ホストに直接インストールしてはいけません。
2. **ホストで実行してよいのは次のコマンドだけ。**
   - `docker` / `docker compose`
   - `git` / `gh`
   - macOS と Ubuntu の両方に標準で入っている OS コマンド：`cat` `ls` `grep` `find` `sed` `awk` `xargs` `cp` `mv` `rm` `tar` `curl` `ps` `sleep` など

   ただし、標準で入っていても次のものは使ってはいけません。
   - 言語ランタイムとビルドツール：`python3` `perl` `ruby` `make` など
   - 任意のコードを実行できるもの：`sh` `bash` `zsh` `eval` `source` `ssh` など
   - ホストの設定を変えるもの：`sudo` `apt` `brew` `crontab` など

   許可するコマンドの一覧は `.claude/hooks/host-guard.sh` の `ALLOW` にあります。`sed -i` や `date -d` のように macOS（BSD 版）と Ubuntu（GNU 版）で書き方が違うオプションは、README やスクリプトに書かないでください。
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

## 作業を始める前

- `docs/dev/architecture.md` を読み、システムの全体像を把握してから作業する。
- 過去の決定に関わる変更をする場合は、`docs/dev/decisions/` の関連する ADR も読む。
- 機能の追加・変更・削除を実装するときは、`record-spec` スキルに従って `docs/dev/specs/` に実装指示書を作り、修正の指示を受けるたびに最終形へ書き換える。

## 作業の完了条件

- 変更後のテストや動作確認も、コンテナ内で実行して結果を確認する。
- `compose.yaml` のサービス・ポート、`.env.example` のキー、セットアップ手順、よく使うコマンドのどれかを変えたら、`update-readme` スキルに従って README.md を更新する。README はルートの1つだけにし、clone したばかりの人に向けて書く。
- ユーザーから見える機能を追加・変更・削除したら、`update-user-guide` スキルに従って `docs/user-guide.md` を更新する。内部だけの変更では更新しない。
- 複数の案から1つを選んだとき、試した方法を採用しなかったとき、過去の決定を覆したときは、小さな判断でも `record-decision` スキルに従って ADR を書く。
- サービス・ディレクトリ・主要なモジュール、データの流れ、外部との連携を変えたら、`update-architecture` スキルに従って `docs/dev/architecture.md` を更新する。
- 機能の実装をコミットするときは、実装指示書を同じコミットに含め、コミットメッセージに `Spec: docs/dev/specs/NNNN-xxx.md` の行を入れる。
