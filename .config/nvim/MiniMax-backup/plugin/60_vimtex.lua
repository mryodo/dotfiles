local add = vim.pack.add
local now, now_if_args, later = Config.now, Config.now_if_args, Config.later
now(function()
	add({ "https://github.com/lervag/vimtex" })
	vim.g.vimtex_view_method = "skim" -- For Wayland compatibility, avoid xdotool
	vim.g.vimtex_context_pdf_viewer = "skim" -- External PDF viewer for the Vimtex menu
	-- vim.g.vimtex_view_general_options = "file:///@pdf"

	vim.g.vimtex_compiler_latexmk = {
		options = {
			"-shell-escape",
			"-verbose",
			"-file-line-error",
			"-synctex=1",
			"-interaction=nonstopmode",
		},
	}
	vim.g.vimtex_view_skim_activate = 1
	vim.g.vimtex_view_skim_sync = 1
	-- vim.opt.conceallevel = 1
	-- vim.g.tex_conceal = "abdmg"
	-- Formatting settings
	vim.g.vimtex_format_enabled = true -- Enable formatting with latexindent
	vim.g.vimtex_format_program = "latexindent"
	vim.g.vimtex_fold_enabled = 1
	vim.g.vimtex_fold_manual = 1
	-- Indentation settings
	--vim.g.vimtex_indent_enabled = false -- Disable auto-indent from Vimtex
	--vim.g.tex_indent_items = false  -- Disable indent for enumerate
	--vim.g.tex_indent_brace = false  -- Disable brace indent

	-- Suppression settings
	vim.g.vimtex_quickfix_mode = 0 -- Suppress quickfix on save/build
	vim.g.vimtex_log_ignore = { -- Suppress specific log messages
		"Underfull",
		"Overfull",
		"specifier changed to",
		"Token not allowed in a PDF string",
	}

	-- Other settings
	vim.g.vimtex_mappings_enabled = false -- Disable default mappings
	vim.g.tex_flavor = "latex" -- Set file type for TeX files
	vim.api.nvim_create_autocmd("FileType", {
		pattern = "tex",
		-- group = my_augroup,
		desc = "set keymap for tex",
		callback = function()
			local bufmap = function(mode, lhs, rhs, desc)
				vim.keymap.set(mode, lhs, rhs, {
					buffer = true,
					noremap = false,
					silent = true,
					desc = desc,
				})
			end

			bufmap("n", "<LocalLeader>lt", "<Plug>(vimtex-toc-toggle)")
			bufmap("n", "<LocalLeader>ll", "<Plug>(vimtex-compile)")
			bufmap("n", "<LocalLeader>lc", "<Plug>(vimtex-clean)")
			bufmap("n", "<LocalLeader>lv", "<Plug>(vimtex-view)")
			bufmap("n", "<LocalLeader>lk", "<Plug>(vimtex-stop)")
			bufmap("n", "<LocalLeader>lm", "<Plug>(vimtex-toggle-main)")
			bufmap("n", "<LocalLeader>la", "<Plug>(vimtex-context-menu)")
			bufmap("n", "<LocalLeader>lo", "<Plug>(vimtex-compile-output)")
			bufmap("n", "<LocalLeader>ss", "<Plug>(vimtex-env-surround-line)")
			bufmap("n", "<LocalLeader>s", "<Plug>(vimtex-env-surround-operator)")
			bufmap("x", "<LocalLeader>s", "<Plug>(vimtex-env-surround-visual)")
		end,
	})
end)
