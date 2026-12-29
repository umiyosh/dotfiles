# and comment out plofiler dump command at .zshrc
# zmodload zsh/zprof
#
export EDITOR='mvim'
export XDG_CONFIG_HOME="$HOME/.config"
. "$HOME/.cargo/env"
# gvm を source した直後に
unfunction cd 2>/dev/null || true


# Go のビルドキャッシュは、印のファイル（下の on）があり、外付け（/Volumes/data）がつながっていて書けるときだけ外付けに置く。
# 印が無い間は外付けを見もしない（故障したディスクがつながっても使わない）。前に外付けを指した値が残っていれば消す。
# 外付けが無い場所（会社など）や sandbox の中で書けないときは、既定の ~/Library/Caches/go-build を使う。
# bin/go-cache-trim が上限まで減らす（内蔵も外付けも 8 GB。内蔵は launchd、外付けは .zshrc から）。
# 前の置き場（old）を指した値が、開いたままのシェルから引き継がれていたら、選び直す。
_go_cache_select() {
  local ext=/Volumes/data/build-cache/20261230/go-build old=/Volumes/data/go-build on=~/.config/build-cache/use-external
  if [[ -z "$GOCACHE" || "$GOCACHE" == "$ext" || "$GOCACHE" == "$old" ]]; then
    if [[ -e "$on" && -d "$ext" && -w "$ext" ]]; then
      export GOCACHE="$ext"
    else
      unset GOCACHE
    fi
  fi
}
_go_cache_select
