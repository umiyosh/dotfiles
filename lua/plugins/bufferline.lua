return {
  {
    -- バッファーを上部に表示してくれるやつ
    "akinsho/bufferline.nvim",
    cond = not vim.g.vscode,
    version = "*",
    event = "VimEnter",
    init = function()
      -- vim.F.if_nil は 0.13 で非推奨（0.14 から警告、0.15 で削除予定）。bufferline は 4.9.1 以降
      -- 更新が無く highlights.lua で使い続けているため、同じ意味の vim.nonnil へ差し替える
      if vim.nonnil and vim.F then
        vim.F.if_nil = vim.nonnil
      end
    end,
    config = function()
      require("bufferline").setup{
        options = {
          diagnostics = "coc",
          diagnostics_indicator = function(count, level)
            local icon = level:match("error") and " " or " "
            return " " .. icon .. count
          end,
          themable = true,
          color_icons = true,
          offsets = {
            {
              filetype = "fern",
              text = function()
                return vim.fn.getcwd()
              end,
              highlight = "Directory",
              text_align = "left"
            }
          }
        }
      }
    end,
  },
}
