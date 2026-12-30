#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash)
# Claude がホストで実行しようとするコマンドを検査し、ホワイトリスト外の先頭語があればブロックする。
#   exit 0 = 許可 / exit 2 = ブロック（stderr の内容が Claude に返される）
#
# 検査方法: コマンドを ; && || | & 改行 ( ) ` $( で区切り、各区切りの先頭語を ALLOW と照合する。
#   - クォート内の文字列とヒアドキュメント本文は検査しない
#     （docker compose exec app sh -c "npm test" のように、コンテナへ渡す中身は自由）
#   - ベストエフォートの防御であり、完全なサンドボックスではない

# ---- ホストで許可するコマンド（先頭語） -------------------------------------
ALLOW=(
  docker
  cat ls cd pwd echo printf grep head tail find tree wc diff sort uniq
  mkdir cp mv rm touch chmod ln
  git gh
  id true false test '[' sleep
  for done fi
)
# ---------------------------------------------------------------------------

input=$(cat)

# JSON から tool_input.command を取り出す（jq → python3 の順で試す）
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // ""')
elif command -v python3 >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("command",""))')
else
  echo "host-guard: jq も python3 も見つからず、コマンドを検査できないためブロックしました。ホストに jq を入れてください。" >&2
  exit 2
fi

# コマンドをセグメントに分割（1 行 = 1 セグメント）
split_segments() {
  awk '
  { buf = buf $0 "\n" }
  END {
    n = length(buf); i = 1; q = ""; pend = ""; out = ""
    while (i <= n) {
      c  = substr(buf, i, 1)
      c2 = substr(buf, i, 2)
      # クォート内は読み飛ばす
      if (q == "\047") { if (c == "\047") q = ""; i++; continue }
      if (q == "\"")   { if (c == "\\") { i += 2; continue } if (c == "\"") q = ""; i++; continue }
      if (c == "\047" || c == "\"") { q = c; out = out "Q"; i++; continue }
      if (c == "\\") { out = out substr(buf, i, 2); i += 2; continue }
      # ${VAR} と $(( 算術 )) はそのまま読み飛ばす
      if (c2 == "${") { e = index(substr(buf, i), "}"); if (e == 0) e = n - i + 1; out = out "V"; i += e; continue }
      if (substr(buf, i, 3) == "$((") { e = index(substr(buf, i), "))"); if (e == 0) e = n - i; out = out "V"; i += e + 1; continue }
      # $( はコマンド置換なので区切りとして扱い、中身も検査する
      if (c2 == "$(") { out = out "\n"; i += 2; continue }
      # ヒアドキュメント: 終端語を覚えて、次の改行から本文を読み飛ばす
      if (c2 == "<<" && substr(buf, i, 3) != "<<<") {
        j = i + 2; if (substr(buf, j, 1) == "-") j++
        while (substr(buf, j, 1) ~ /[ \t]/) j++
        t = ""
        while (j <= n && substr(buf, j, 1) ~ /[A-Za-z0-9_\047"]/) { ch = substr(buf, j, 1); if (ch != "\047" && ch != "\"") t = t ch; j++ }
        if (t != "") { pend = t; out = out " "; i = j; continue }
      }
      if (c == "\n") {
        out = out "\n"; i++
        if (pend != "") {
          while (i <= n) {
            e = index(substr(buf, i), "\n"); if (e == 0) e = n - i + 2
            line = substr(buf, i, e - 1); i += e
            sub(/^\t+/, "", line)
            if (line == pend) break
          }
          pend = ""
        }
        continue
      }
      # リダイレクト中の & (2>&1, &>, >&) は区切りではない
      if (c == "&") {
        p = substr(buf, i - 1, 1); nx = substr(buf, i + 1, 1)
        if (p == ">" || p == "<" || nx == ">") { out = out c; i++; continue }
      }
      if (c ~ /[;&|()`]/) { out = out "\n"; i++; continue }
      out = out c; i++
    }
    print out
  }'
}

allow_re="^($(printf '%s|' "${ALLOW[@]}" | sed -e 's/[][]/\\&/g' -e 's/|$//'))$"

while IFS= read -r seg; do
  # 先頭の空白・制御キーワード・環境変数代入を取り除いてから先頭語を取り出す
  while :; do
    seg="${seg#"${seg%%[![:space:]]*}"}"
    if   [[ $seg =~ ^(\{|\}|!|if|then|else|elif|do|while|until|time)([[:space:]]+|$) ]]; then seg="${seg#"${BASH_REMATCH[0]}"}"
    elif [[ $seg =~ ^[A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*([[:space:]]+|$) ]]; then seg="${seg#"${BASH_REMATCH[0]}"}"
    else break
    fi
  done
  [ -z "$seg" ] && continue
  first="${seg%%[[:space:]]*}"
  first="${first##*/}"                     # /usr/bin/npm → npm
  if ! [[ $first =~ $allow_re ]]; then
    cat >&2 <<EOF
host-guard: ホストでの '$first' の実行は禁止されています（CLAUDE.md「実行環境のルール」参照）。
コンテナ内で実行してください。例:
  docker compose run --rm <service> $first ...
  docker compose exec <service> $first ...
必要なツールがコンテナにない場合は、ホストに入れずに Dockerfile / compose.yaml に追加してください。
EOF
    exit 2
  fi
done < <(printf '%s\n' "$cmd" | split_segments)

exit 0
