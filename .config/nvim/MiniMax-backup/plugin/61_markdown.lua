local add = vim.pack.add
local now, now_if_args, later = Config.now, Config.now_if_args, Config.later

later(function()
	-- add("MeanderingProgrammer/render-markdown.nvim")
	-- require("render-markdown").setup({
	-- 	checkbox = {
	-- 		enabled = false,
	-- 	},
	-- })
	add({
		"https://github.com/OXY2DEV/markview.nvim",

		-- Completion for `blink.cmp`
		-- depends = { "saghen/blink.cmp" },
	})

	-- vim.api.nvim_set_hl(0, "MarkviewHeading1", { bg = "#2c4249", fg = "#b3daf9", bold = true, blend = 50 })
	-- vim.api.nvim_set_hl(0, "MarkviewHeading2", { bg = "#2c4249", fg = "#b3daf9", bold = true, blend = 50 })
	-- vim.api.nvim_set_hl(0, "MarkviewHeading3", { bg = "#2c4249", fg = "#b3daf9", bold = true, blend = 50 })
	-- vim.api.nvim_set_hl(0, "MarkviewHeading4", { bg = "#2c4249", fg = "#b3daf9", bold = true, blend = 50 })
	-- vim.api.nvim_set_hl(0, "MarkviewHeading5", { bg = "#2c4249", fg = "#b3daf9", bold = true, blend = 50 })
	require("markview").setup({
		markdown_inline = {
			checkboxes = {
				enable = false,
			},
		},
		markdown = {
			list_items = {
				marker_minus = {
					add_padding = true,
					text = "▬", -- change to whatever bullet you like
					hl = "MarkviewListItemMinus",
				},
			},
		},
	})
	add({ "https://github.com/bngarren/checkmate.nvim" })
	require("checkmate").setup({
		metadata = {
			due = {
				key = "<leader>TD",
				style = { fg = "#b3daf9", bold = true },
				get_value = function()
					-- tomorrow's date (a very naive implementation)
					local t = os.date("*t")
					t.day = t.day + 1
					local tomorrow = os.time(t)
					return os.date("%m/%d/%y", tomorrow)
				end,
			},
		},
		todo_states = {
			-- Built-in states (cannot change markdown or type)
			unchecked = { marker = "○" },
			checked = { marker = "✔" },

			-- Custom states
			in_progress = {
				marker = "◐",
				markdown = ".", -- Saved as `- [.]`
				type = "incomplete", -- Counts as "not done"
				order = 50,
			},
			cancelled = {
				marker = "✗",
				markdown = "c", -- Saved as `- [c]`
				type = "complete", -- Counts as "done"
				order = 2,
			},
			on_hold = {
				marker = "⏸",
				markdown = "/", -- Saved as `- [/]`
				type = "inactive", -- Ignored in counts
				order = 100,
			},
		},
	})
end)
