local now, add, later = MiniDeps.now, MiniDeps.add, MiniDeps.later
later(function()
	add("serhez/bento.nvim")
	require("bento").setup({})
end)
