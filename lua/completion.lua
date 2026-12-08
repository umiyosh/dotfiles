-- ----------------------------------------------------------------------------
-- 補完・履歴 Complete
-- ----------------------------------------------------------------------------
vim.opt.wildmenu = true              -- コマンド補完を強化
vim.opt.wildchar = string.byte('\t') -- コマンド補完を開始するキー
vim.opt.wildmode = "list:full"       -- リスト表示，最長マッチ
vim.opt.complete:append('k')         -- 補完に辞書ファイル追加

-- Antigravity CLI (agy) はプロンプト編集に jetski-prompt-*.txt を渡す。
-- filetype が text のままだと coc-nvim.lua の b:coc_suggest_disable でパス補完まで止まるため、
-- プロンプトとして markdown 扱いにする。
vim.filetype.add({
    pattern = { ['.*/jetski%-prompt%-[^/]*%.txt'] = 'markdown' },
})

-- Ex-modeでの<C-p><C-n>をzshのヒストリ補完っぽくする
vim.keymap.set('c', '<C-p>', '<Up>', { noremap = true })
vim.keymap.set('c', '<Up>', '<C-p>', { noremap = true })
vim.keymap.set('c', '<C-n>', '<Down>', { noremap = true })
vim.keymap.set('c', '<Down>', '<C-n>', { noremap = true })
