local now, add, later = MiniDeps.now, MiniDeps.add, MiniDeps.later

later(function()
  add({
    source = "OXY2DEV/markview.nvim",

    -- Completion for `blink.cmp`
    -- depends = { "saghen/blink.cmp" },
  })

  vim.api.nvim_set_hl(0, "MarkviewHeading1", { bg = "#00324f", fg = "#b3daf9", bold = true, blend = 50 })
  vim.api.nvim_set_hl(0, "MarkviewHeading2", { bg = "#00324f", fg = "#b3daf9", bold = true, blend = 50 })
  vim.api.nvim_set_hl(0, "MarkviewHeading3", { bg = "#00324f", fg = "#b3daf9", bold = true, blend = 50 })
  vim.api.nvim_set_hl(0, "MarkviewHeading4", { bg = "#00324f", fg = "#b3daf9", bold = true, blend = 50 })
  vim.api.nvim_set_hl(0, "MarkviewHeading5", { bg = "#00324f", fg = "#b3daf9", bold = true, blend = 50 })
  require("markview").setup({})
  add("bngarren/checkmate.nvim")
  require("checkmate").setup()
end)
