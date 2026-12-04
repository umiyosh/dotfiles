#!/bin/bash
# ~/dotfiles/vim-plug-update.sh を launchd（ai.umiyosh.vim-plug-update）から実行するラッパー。
# 上限時間、実行中の印、ログによる失敗判定、ログの世代管理を受け持ち、結果を status.json に書く。
# PATH と LANG は plist が渡す。ログイン shell を挟むと、利用者の設定（Dropbox 上のファイルや API キー）まで読むため挟まない。
# VIM_PLUG_UPDATE_* は試験用の差し替え口で、本番の plist は渡さない。
set -u

base="${VIM_PLUG_UPDATE_BASE:-$HOME/Library/Application Support/vim-plug-update}"
script="${VIM_PLUG_UPDATE_SCRIPT:-$HOME/dotfiles/vim-plug-update.sh}"
limit="${VIM_PLUG_UPDATE_TIMEOUT:-900}"
keep_days=14
logdir="$base/logs"
status="$base/status.json"

if [[ ! $limit =~ ^[1-9][0-9]*$ ]]; then
  echo "VIM_PLUG_UPDATE_TIMEOUT は正の整数（秒）で指定する: $limit" >&2
  exit 2
fi

mkdir -p "$logdir"

# ISO 8601（+09:00 形式のオフセット付き）
iso() {
  local d
  d=$(date '+%Y-%m-%dT%H:%M:%S%z')
  printf '%s:%s' "${d:0:22}" "${d:22:2}"
}

stamp() {
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    printf '%s %s\n' "$(iso)" "$line"
  done
}

started=$(iso)
log="$logdir/vim-plug-update-$(date '+%Y%m%d-%H%M%S').log"

# 引数: status exit_code error_lines finished_at（null 以外の finished_at は引用符付きで渡す）
# 読み手が書きかけのファイルを見ないよう、同じディレクトリの一時ファイルに書いてから rename する
write_status() {
  local tmp
  tmp=$(mktemp "$base/.status.XXXXXX")
  printf '{"status":"%s","started_at":"%s","finished_at":%s,"exit_code":%s,"error_lines":%s,"timeout_sec":%d,"log":"%s"}\n' \
    "$1" "$started" "$4" "$2" "$3" "$limit" "$log" > "$tmp"
  chmod 644 "$tmp"
  mv -f "$tmp" "$status"
}

descendants() {
  local c
  for c in $(/usr/bin/pgrep -P "$1"); do
    descendants "$c"
    echo "$c"
  done
}

# 子のプロセスグループと、グループを抜けた子孫の両方を止める。TERM で 5 秒待ち、残りは KILL
kill_tree() {
  local pids p alive _
  # shellcheck disable=SC2207 # pgrep の出力は PID の数字だけ
  pids=($(descendants "$1") "$1")
  kill -TERM -- "-$1" "${pids[@]}" 2>/dev/null
  for _ in 1 2 3 4 5; do
    alive=0
    for p in "${pids[@]}"; do
      kill -0 "$p" 2>/dev/null && alive=1
    done
    (( alive )) || return 0
    sleep 1
  done
  kill -KILL -- "-$1" "${pids[@]}" 2>/dev/null
}

child=
terminated=0
trap 'terminated=1; [ -n "$child" ] && kill_tree "$child"' TERM INT HUP

fifo="$base/.out.$$"
trap 'rm -f "$fifo"' EXIT
rm -f "$fifo"
mkfifo "$fifo"

printf '%s === start %s (timeout %ds) ===\n' "$started" "$script" "$limit" >> "$log"
write_status running null null null

stamp < "$fifo" >> "$log" &
stamper=$!

# 子を独立したプロセスグループで起動し、上限を超えたときにグループごと止められるようにする
set -m
"$script" < /dev/null > "$fifo" 2>&1 &
child=$!
set +m

timed_out=0
deadline=$((SECONDS + limit))
while kill -0 "$child" 2>/dev/null; do
  if (( SECONDS >= deadline )); then
    timed_out=1
    kill_tree "$child"
    break
  fi
  sleep 1
done
wait "$child"
rc=$?
(( timed_out )) && rc=124

# 出力の書き手が全部終われば stamp は自分で終わる。書き手が逃げ残っていても 10 秒で打ち切る
for _ in 1 2 3 4 5 6 7 8 9 10; do
  kill -0 "$stamper" 2>/dev/null || break
  sleep 1
done
kill "$stamper" 2>/dev/null
wait "$stamper" 2>/dev/null

# 「HEAD is now at <件名>」は他人のコミット件名を含むので、判定から外す
errors=$(/usr/bin/grep -v 'HEAD is now at' "$log" | /usr/bin/grep -cE 'Error|Failed|E5108')

if (( timed_out )); then
  result=timeout
elif (( rc != 0 || errors > 0 || terminated )); then
  result=failed
else
  result=success
fi

finished=$(iso)
printf '%s === end status=%s exit_code=%d error_lines=%d ===\n' "$finished" "$result" "$rc" "$errors" >> "$log"
write_status "$result" "$rc" "$errors" "\"$finished\""

/usr/bin/find "$logdir" -maxdepth 1 -type f -name 'vim-plug-update-*.log' -mtime +"$keep_days" -delete

if [[ $result == success ]]; then
  exit 0
fi
(( rc != 0 )) && exit "$rc"
exit 1
