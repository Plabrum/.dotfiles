-- Ctrl+hjkl: move between vim splits, and cross into tmux panes at the edge,
-- via vim-tmux-navigator. The tmux side lives in ~/.config/tmux/tmux.conf.
--
-- Inside Rex (and not in tmux), `config.rex` owns these keys instead.

if vim.env.REX_BLOCK ~= nil and vim.env.TMUX == nil then
  return
end

local util = require("config.util")

-- The plugin's own default mappings would otherwise be sourced after this file
-- and replace the ones below.
vim.g.tmux_navigator_no_mappings = 1
vim.pack.add({ util.gh("christoomey/vim-tmux-navigator") })

---@type table<string, { cmd: string, desc: string }>
local nav = {
  ["<C-h>"] = { cmd = "TmuxNavigateLeft", desc = "Move focus left" },
  ["<C-j>"] = { cmd = "TmuxNavigateDown", desc = "Move focus down" },
  ["<C-k>"] = { cmd = "TmuxNavigateUp", desc = "Move focus up" },
  ["<C-l>"] = { cmd = "TmuxNavigateRight", desc = "Move focus right" },
}

for lhs, m in pairs(nav) do
  vim.keymap.set("n", lhs, "<cmd>" .. m.cmd .. "<CR>", { desc = m.desc })
end
