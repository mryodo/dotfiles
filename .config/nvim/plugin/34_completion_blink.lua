local add = vim.pack.add
local now, now_if_args, later = Config.now, Config.now_if_args, Config.later

later(function()
  add({
    "https://github.com/rafamadriz/friendly-snippets",
    "https://github.com/L3MON4D3/LuaSnip",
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
    "https://github.com/L3MON4D3/LuaSnip",
    "https://github.com/rafamadriz/friendly-snippets",
    -- "mini.snippets",
    "https://github.com/onsails/lspkind.nvim",
    "https://github.com/folke/lazydev.nvim",
    { src = "https://github.com/saghen/blink.cmp", version = "v1.10.2" }, -- check releases for latest tag
  })
  require("blink.cmp").setup({

    fuzzy = { implementation = "lua" },
    snippets = { preset = "luasnip" },
    -- friendly_snippets = true,
    keymap = {
      ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
      ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      ["<CR>"] = { "accept", "fallback" },
    },
    appearance = {
      use_nvim_cmp_as_default = true,
      nerd_font_variant = "mono",
    },

    completion = {
      accept = {
        auto_brackets = {
          enabled = true,
        },
      },

      menu = {
        border = "none",
        scrollbar = false,
        winblend = 0,
        winhighlight = table.concat({
          "Normal:BlinkCmpMenu",
          "FloatBorder:BlinkCmpMenu",
          "CursorLine:BlinkCmpMenuSelection",
          "Search:None",
        }, ","),

        draw = {
          padding = { 1, 1 },
          gap = 1,

          columns = {
            { "kind_icon",  "label", "label_description", gap = 1 },
            { "source_name" },
          },

          components = {
            kind_icon = {
              text = function(ctx)
                return ctx.kind_icon .. " "
              end,
            },

            label = {
              text = function(ctx)
                return ctx.label
              end,
              highlight = function(ctx)
                return ctx.deprecated and "BlinkCmpLabelDeprecated" or "BlinkCmpLabel"
              end,
            },

            label_description = {
              text = function(ctx)
                return ctx.label_description
              end,
              highlight = "BlinkCmpLabelDescription",
            },

            source_name = {
              text = function(ctx)
                return "[" .. ctx.source_name .. "]"
              end,
              highlight = "BlinkCmpSource",
            },
          },
        },
      },

      documentation = {
        auto_show = true,
        auto_show_delay_ms = 250,
        window = {
          border = "none",
          scrollbar = false,
          winblend = 0,
          winhighlight = table.concat({
            "Normal:BlinkCmpDoc",
            "FloatBorder:BlinkCmpDoc",
            "EndOfBuffer:BlinkCmpDoc",
          }, ","),
        },
      },

      ghost_text = {
        enabled = true,
      },
    },

    signature = {
      enabled = true,
      window = {
        border = "none",
        scrollbar = false,
        winblend = 0,
        winhighlight = table.concat({
          "Normal:BlinkCmpSignatureHelp",
          "FloatBorder:BlinkCmpSignatureHelp",
        }, ","),
      },
    },

    -- fuzzy = { implementation = "lua" },
    -- snippets = { preset = "luasnip" },
    -- -- friendly_snippets = true,
    -- keymap = {
    --   ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
    --   ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
    --   ["<CR>"] = { "accept", "fallback" },
    -- },
    -- sources = {
    --   default = {
    --     "path",
    --     "snippets",
    --     "buffer",
    --     "lsp",
    --     "lazydev",
    --   },
    --   providers = {
    --     lazydev = {
    --       name = "Development",
    --       module = "lazydev.integrations.blink",
    --     },
    --   },
    -- },
    -- completion = {
    --   list = {
    --     selection = {
    --       preselect = function(ctx)
    --         return ctx.mode ~= "cmdline" and not require("blink.cmp").snippet_active({ direction = 1 })
    --       end,
    --     },
    --   },
    --   menu = {
    --     -- Minimum width should be controlled by components
    --     min_width = 1,
    --     draw = {
    --       columns = {
    --         { "kind_icon" },
    --         { "label",    "label_description", gap = 1 },
    --         { "provider" },
    --       },
    --       components = {
    --         provider = {
    --           text = function(ctx)
    --             return "[" .. ctx.item.source_name:sub(1, 3):upper() .. "]"
    --           end,
    --         },
    --         kind_icon = {
    --           text = function(ctx)
    --             if ctx.source_name ~= "Path" then
    --               return require("lspkind").symbol_map[ctx.kind] or "" .. ctx.icon_gap
    --             end
    --
    --             local is_unknown_type = vim.tbl_contains({ "link", "socket", "fifo", "char", "block", "unknown" },
    --               ctx.item.data.type)
    --             local mini_icon, _ = require("mini.icons").get(
    --               is_unknown_type and "os" or ctx.item.data.type,
    --               is_unknown_type and "" or ctx.label
    --             )
    --
    --             return (mini_icon or ctx.kind_icon) .. ctx.icon_gap
    --           end,
    --
    --           highlight = function(ctx)
    --             if ctx.source_name ~= "Path" then return ctx.kind_hl end
    --
    --             local is_unknown_type = vim.tbl_contains({ "link", "socket", "fifo", "char", "block", "unknown" },
    --               ctx.item.data.type)
    --             local mini_icon, mini_hl = require("mini.icons").get(
    --               is_unknown_type and "os" or ctx.item.data.type,
    --               is_unknown_type and "" or ctx.label
    --             )
    --             return mini_icon ~= nil and mini_hl or ctx.kind_hl
    --           end,
    --         },
    --
    --       },
    --     },
    --   },
    --   documentation = {
    --     auto_show = true,
    --     auto_show_delay_ms = 0,
    --     update_delay_ms = 50,
    --     window = {
    --       winblend = vim.o.pumblend,
    --     },
    --   },
    -- },
    -- signature = {
    --   enabled = true,
    --   window = {
    --     show_documentation = true,
    --     winblend = vim.o.pumblend,
    --   },
    -- },
    --
    --
    -- appearance = {
    --   nerd_font_variant = "mono",
    -- },
    --
    -- completion = {
    --   menu = {
    --     border = "rounded",
    --     winblend = 0,
    --     scrollbar = false,
    --     max_height = 12,
    --
    --     winhighlight = table.concat({
    --       "Normal:BlinkCmpMenu",
    --       "FloatBorder:BlinkCmpMenuBorder",
    --       "CursorLine:BlinkCmpMenuSelection",
    --       "Search:None",
    --     }, ","),
    --
    --     draw = {
    --       columns = {
    --         { "kind_icon", gap = 1 },
    --         { "label",     "label_description", gap = 1 },
    --         { "kind" },
    --       },
    --     },
    --   },
    --
    --   documentation = {
    --     auto_show = true,
    --     auto_show_delay_ms = 250,
    --
    --     window = {
    --       border = "rounded",
    --       winblend = 0,
    --
    --       winhighlight = table.concat({
    --         "Normal:BlinkCmpDoc",
    --         "FloatBorder:BlinkCmpDocBorder",
    --         "CursorLine:BlinkCmpDocCursorLine",
    --         "Search:None",
    --       }, ","),
    --     },
    --   },
    --
    --   ghost_text = {
    --     enabled = true,
    --   },
    -- },
    --
    -- signature = {
    --   enabled = true,
    --
    --   window = {
    --     border = "rounded",
    --     winblend = 0,
    --
    --     winhighlight = table.concat({
    --       "Normal:BlinkCmpSignatureHelp",
    --       "FloatBorder:BlinkCmpSignatureHelpBorder",
    --     }, ","),
    --   },
    -- },

  })


  vim.api.nvim_set_hl(0, "BlinkCmpMenu", {
    link = "Pmenu",
  })

  vim.api.nvim_set_hl(0, "BlinkCmpMenuSelection", {
    link = "PmenuSel",
  })

  vim.api.nvim_set_hl(0, "BlinkCmpDoc", {
    link = "NormalFloat",
  })

  vim.api.nvim_set_hl(0, "BlinkCmpSignatureHelp", {
    link = "NormalFloat",
  })

  vim.api.nvim_set_hl(0, "BlinkCmpLabel", {
    link = "Pmenu",
  })

  vim.api.nvim_set_hl(0, "BlinkCmpLabelDeprecated", {
    link = "DiagnosticDeprecated",
  })

  vim.api.nvim_set_hl(0, "BlinkCmpLabelDescription", {
    link = "Comment",
  })

  vim.api.nvim_set_hl(0, "BlinkCmpSource", {
    link = "Comment",
  })

  vim.api.nvim_set_hl(0, "BlinkCmpGhostText", {
    link = "Comment",
  })

  -- vim.api.nvim_set_hl(0, "Pmenu", { link = "NormalFloat" })
  -- vim.api.nvim_set_hl(0, "PmenuSel", { link = "Visual" })
  -- vim.api.nvim_set_hl(0, "FloatBorder", { link = "Comment" })
  -- vim.api.nvim_set_hl(0, "Pmenu", { bg = "NONE" })
  -- -- vim.api.nvim_set_hl(0, "PmenuSel", { bg = "NONE" })
  -- vim.api.nvim_set_hl(0, "PmenuSbar", { bg = "NONE" })
  -- vim.api.nvim_set_hl(0, "PmenuThumb", { bg = "NONE" })
end)
