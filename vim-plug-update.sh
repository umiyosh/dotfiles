#!/bin/zsh -f
# -f: 利用者の zsh 設定を読まない。launchd からは plist の PATH で動き、手で叩いたときは呼び出し元の環境を引き継ぐ
set -e

# nvim-treesitter の build（:TSUpdate）は非同期で +qa に打ち切られるため、parser 更新の完了を待ってから終了する
nvim --headless "+Lazy! sync" "+lua require('nvim-treesitter').update():wait(300000)" +qa

