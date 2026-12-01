-- Ctrl+hjkl: move between vim splits, and cross into tmux or Rex panes at
-- the edge. Rex's side lives in ~/.config/rex/init.lua.

local util = require("config.util")

-- The plugin's own default mappings would otherwise be sourced after this file
-- and replace the ones below.
vim.g.tmux_navigator_no_mappings = 1
vim.pack.add({ util.gh("christoomey/vim-tmux-navigator") })

-- Inside Rex (and not inside tmux), do the same thing by hand: move between
-- vim splits, and at the edge hand off to `rex focus <dir>`. The Rex side
-- (~/.config/rex/init.lua) passes ctrl+hjkl through to nvim, so this is the
-- only place that decides.
---@type table<string, { wincmd: string, rex: string, tmux: string }>
local nav = {
  ["<C-h>"] = { wincmd = "h", rex = "left", tmux = "TmuxNavigateLeft" },
  ["<C-l>"] = { wincmd = "l", rex = "right", tmux = "TmuxNavigateRight" },
  ["<C-j>"] = { wincmd = "j", rex = "down", tmux = "TmuxNavigateDown" },
  ["<C-k>"] = { wincmd = "k", rex = "up", tmux = "TmuxNavigateUp" },
}
local in_rex = vim.env.REX_BLOCK ~= nil and vim.env.TMUX == nil
for lhs, d in pairs(nav) do
  local desc = "Move focus " .. d.rex
  if in_rex then
    vim.keymap.set("n", lhs, function()
      local before = vim.api.nvim_get_current_win()
      vim.cmd.wincmd(d.wincmd)
      if vim.api.nvim_get_current_win() == before then
        -- focus_mru (in the Rex config) picks the most recently used pane
        -- on that side, like tmux, rather than Rex's positional choice.
        vim.system({ "rex", "do", "focus_mru", "direction=" .. d.rex })
      end
    end, { desc = desc })
  else
    vim.keymap.set("n", lhs, "<cmd>" .. d.tmux .. "<CR>", { desc = desc })
  end
end
