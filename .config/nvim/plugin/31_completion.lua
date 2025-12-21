local now, add, later = MiniDeps.now, MiniDeps.add, MiniDeps.later

later(function()
  add({
    source = "L3MON4D3/LuaSnip",
    depends = { "rafamadriz/friendly-snippets" },
  })
  require("luasnip.loaders.from_vscode").lazy_load()
  local ls = require("luasnip")

  vim.keymap.set({ "i" }, "<C-K>", function()
    ls.expand()
  end, { silent = true })
  vim.keymap.set({ "i", "s" }, "<C-L>", function()
    ls.jump(1)
  end, { silent = true })
  vim.keymap.set({ "i", "s" }, "<C-J>", function()
    ls.jump(-1)
  end, { silent = true })

  vim.keymap.set({ "i", "s" }, "<C-E>", function()
    if ls.choice_active() then
      ls.change_choice(1)
    end
  end, { silent = true })

  add({
    source = "saghen/blink.cmp",
    checkout = "v1.7.0", -- check releases for latest tag
    depends = {
      "L3MON4D3/LuaSnip",
      "rafamadriz/friendly-snippets",
      -- "mini.snippets",
      "folke/lazydev.nvim",
    },
  })
  require("blink.cmp").setup({
    snippets = { preset = "luasnip" },
    -- friendly_snippets = true,
    keymap = {
      ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
      ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      ["<CR>"] = { "accept", "fallback" },
    },
    sources = {
      default = {
        "path",
        "snippets",
        "buffer",
        "lsp",
        "lazydev",
      },
      providers = {
        lazydev = {
          name = "Development",
          module = "lazydev.integrations.blink",
        },
      },
    },
    completion = {
      list = {
        selection = {
          preselect = function(ctx)
            return ctx.mode ~= "cmdline" and not require("blink.cmp").snippet_active({ direction = 1 })
          end,
        },
      },
      menu = {
        -- Minimum width should be controlled by components
        min_width = 1,
        draw = {
          columns = {
            { "kind_icon" },
            { "label", "label_description", gap = 1 },
            { "provider" },
          },
          components = {
            provider = {
              text = function(ctx)
                return "[" .. ctx.item.source_name:sub(1, 3):upper() .. "]"
              end,
            },
          },
        },
      },
      documentation = {
        auto_show = true,
        auto_show_delay_ms = 0,
        update_delay_ms = 50,
        window = {
          winblend = vim.o.pumblend,
        },
      },
    },
    signature = {
      enabled = true,
      window = {
        show_documentation = true,
        winblend = vim.o.pumblend,
      },
    },
  })
  vim.api.nvim_set_hl(0, "Pmenu", { bg = "NONE" })
  -- vim.api.nvim_set_hl(0, "PmenuSel", { bg = "NONE" })
  vim.api.nvim_set_hl(0, "PmenuSbar", { bg = "NONE" })
  vim.api.nvim_set_hl(0, "PmenuThumb", { bg = "NONE" })
end)
