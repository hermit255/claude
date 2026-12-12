---
name: add-service
description: compose.yaml にミドルウェアやアプリのサービス（DB, Redis, キュー, メール, ランタイム等）を追加・変更するときの手順。「〇〇を追加して」「〇〇を使えるようにして」と依頼されたときに使う。
---

# サービス追加の手順

1. **既存の構成を確認する**
   `cat compose.yaml` と `ls` で、既存のサービス・ネットワーク・ボリュームを把握する。

2. **サービス定義を追加する**
   - 公式イメージを使い、タグはメジャーバージョン以上まで固定する（`latest` は使わない）。
   - データを永続化する場所は named volume にし、トップレベルの `volumes:` にも宣言する。
   - 認証情報は `${VAR}` で `.env` から読み込み、`.env.example` にキーとダミー値を追記する。
   - `healthcheck` を書く（例：postgres は `pg_isready`、mysql は `mysqladmin ping`、redis は `redis-cli ping`）。
   - 依存する側のサービスには `depends_on: { <svc>: { condition: service_healthy } }` を追加する。
   - ホストに公開するポートは必要なものだけにし、`"${DB_PORT:-5432}:5432"` のように上書きできる形にする。

3. **アプリ用のツールが必要な場合**
   クライアントライブラリや CLI が必要なら、ホストではなくアプリの Dockerfile に追加する。

4. **検証する（すべて docker コマンドで行う）**
   ```
   docker compose config --quiet
   docker compose up -d <service>
   docker compose ps
   docker compose logs <service> --tail 50
   ```
   アプリからの疎通確認は `docker compose exec <app> ...` で行う。

5. **README.md を更新する**
   `update-readme` スキルに従って、「サービス一覧」と「環境変数」の表を更新する。
