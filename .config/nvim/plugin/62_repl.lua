local add = vim.pack.add
local now, now_if_args, later = Config.now, Config.now_if_args, Config.later

now_if_args(function()
  add({ "https://github.com/goerz/vim-slime" })
  add({
    "https://github.com/jmbuhr/otter.nvim",
    "https://github.com/nvim-treesitter/nvim-treesitter",
    "https://github.com/quarto-dev/quarto-nvim"
  })
  require("quarto").setup({
    debug = false,
    closePreviewOnExit = true,
    lspFeatures = {
      enabled = true,
      chunks = "curly",
      languages = { "r", "python", "julia", "bash", "html" },
      diagnostics = {
        enabled = true,
        triggers = { "BufWritePost" },
      },
      completion = {
        enabled = true,
      },
    },

    codeRunner = {
      enabled = true,
      default_method = "slime", -- "molten", "slime", "iron" or <function>
      ft_runners = {},          -- filetype to runner, ie. `{ python = "molten" }`.
      -- Takes precedence over `default_method`
      never_run = { "yaml" },   -- filetypes which are never sent to a code runner
    },
  })

  vim.g.slime_target = "kitty"
  vim.g.slime_no_mappings = 1
  vim.g.slime_python_ipython = 1

  vim.api.nvim_set_keymap("n", "<leader>s", ":SlimeSend<CR>", { noremap = true, silent = true, desc = "Send to SLIME" }) -- normal mode
  vim.api.nvim_set_keymap(
    "x",
    "<leader>s",
    ":'<,'>SlimeSend<CR>'>",
    { noremap = true, silent = true, desc = "Send to SLIME" }
  ) -- visual mode
  vim.api.nvim_set_keymap(
    "x",
    "<c-c><c-c>",
    ":'<,'>SlimeSend<CR>'>",
    { noremap = true, silent = true, desc = "Send to SLIME" }
  ) -- visual mode
  local runner = require("quarto.runner")
  vim.keymap.set("n", "<leader>rc", runner.run_cell, { desc = "run cell", silent = true })
  vim.keymap.set("n", "<leader>ra", runner.run_above, { desc = "run cell and above", silent = true })
  vim.keymap.set("n", "<leader>rA", runner.run_all, { desc = "run all cells", silent = true })
  vim.keymap.set("n", "<leader>rl", runner.run_line, { desc = "run line", silent = true })
  vim.keymap.set("v", "<leader>rs", runner.run_range, { desc = "run visual range", silent = true })
  vim.keymap.set("n", "<localleader>RA", function()
    runner.run_all(true)
  end, { desc = "run all cells of all languages", silent = true })


  add({ "https://github.com/nvim-neotest/nvim-nio" })
  add({ "https://github.com/klafyvel/nvim-smuggler" })
  require("smuggler").setup({
  })

  vim.keymap.set("n", "<leader>cv", ":SmuggleVisual<CR>", { desc = "smugglr run visual range", silent = true })
  vim.keymap.set("v", "<leader>cv", ":SmuggleVisual<CR>", { desc = "smugglr run visual range", silent = true })



  add({ "https://github.com/matarina/pyrola.nvim" })
  local pyrola = require("pyrola")
  pyrola.setup({
    -- Optional: point to a specific Python (conda/venv).
    -- If omitted, Pyrola uses the active python3 from PATH.
    -- python_path = "~/miniconda3/envs/ds/bin/python",

    -- Optional overrides. When omitted, Pyrola auto-creates and uses
    -- managed kernels named pyrola_<language>.
    kernel_map = {
      --   -- python = "custom-python-kernel",
      --   -- r = "custom-r-kernel",
      julia = "julia-1.12",
    },
    split_horizontal = false,
    split_ratio = 0.65,
    image = {
      cell_width = 20,
      cell_height = 40,
      max_width_ratio = 0.65,
      max_height_ratio = 0.65,
      offset_row = 0,
      offset_col = 0,
      protocol = "auto", -- auto | kitty | iterm2 | none
    },
  })

  -- Keybindings
  vim.keymap.set("n", "<CR>", pyrola.send_statement_definition, { noremap = true })
  vim.keymap.set("v", "<leader>vs", pyrola.send_visual_to_repl, { noremap = true })
  vim.keymap.set("n", "<leader>vb", pyrola.send_buffer_to_repl, { noremap = true })
  vim.keymap.set("n", "<leader>is", pyrola.inspect, { noremap = true })
  vim.keymap.set("n", "<leader>ig", pyrola.show_globals, { noremap = true })
  vim.keymap.set("n", "<leader>ik", pyrola.interrupt_kernel, { noremap = true })
  vim.keymap.set("n", "<leader>im", pyrola.open_history_manager, { noremap = true })
end)
