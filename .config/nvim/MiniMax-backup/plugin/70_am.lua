local add = vim.pack.add
local now, now_if_args, later = Config.now, Config.now_if_args, Config.later
later(function()
  add({ "https://github.com/p5quared/apple-music.nvim" })
  require("apple-music").setup({})
  local nmap_leader = function(suffix, rhs, desc)
    vim.keymap.set("n", "<Leader>" .. suffix, rhs, { desc = desc })
  end
  nmap_leader("qt", "<Cmd>lua require('apple-music').toggle_play()<CR>", "toggle play")
  nmap_leader("q>", "<Cmd>lua require('apple-music').next_track()<CR>", "next track")
  nmap_leader("q<", "<Cmd>lua require('apple-music').previous_track()<CR>", "previous track")
  nmap_leader("qs", "<Cmd>lua require('apple-music').toggle_shuffle()<CR>", "toggle play")
  nmap_leader("qp", "<Cmd>lua require('apple-music').select_playlist()<CR>", "select playlist")
  nmap_leader("qa", "<Cmd>lua require('apple-music').select_album()<CR>", "select album")
  nmap_leader("qt", "<Cmd>lua require('apple-music').select_track()<CR>", "select track")
end)
