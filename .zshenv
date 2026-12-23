# and comment out plofiler dump command at .zshrc
# zmodload zsh/zprof
#
export EDITOR='mvim'
export XDG_CONFIG_HOME="$HOME/.config"
. "$HOME/.cargo/env"
# gvm を source した直後に
unfunction cd 2>/dev/null || true


# Go のビルドキャッシュは、外付け（/Volumes/data）がつながっていて書けるときだけ外付けに置く。
# 外付けが無い場所（会社など）や sandbox の中で書けないときは、既定の ~/Library/Caches/go-build を使う。
# bin/go-cache-trim が上限まで減らす（内蔵 20 GB は launchd、外付け 40 GB は .zshrc から）。
_go_cache_select() {
  local ext=/Volumes/data/go-build
  if [[ -z "$GOCACHE" || "$GOCACHE" == "$ext" ]]; then
    if [[ -d "$ext" && -w "$ext" ]]; then
      export GOCACHE="$ext"
    else
      unset GOCACHE
    fi
  fi
}
_go_cache_select
