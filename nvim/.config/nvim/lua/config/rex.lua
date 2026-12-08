-- Rex integration: Ctrl+hjkl moves between vim splits, and at the edge of
-- the editor hands off to the neighbouring Rex pane. Rex's side lives in
-- ~/.config/rex/init.lua, which passes ctrl+hjkl through to nvim so this is
-- the only place that decides.
--
-- Outside Rex (or in tmux running inside Rex), `config.tmux` owns these keys.

if vim.env.REX_BLOCK == nil or vim.env.TMUX ~= nil then
  return
end

local util = require("config.util")

---@type table<string, { wincmd: string, dir: "left"|"down"|"up"|"right" }>
local nav = {
  ["<C-h>"] = { wincmd = "h", dir = "left" },
  ["<C-j>"] = { wincmd = "j", dir = "down" },
  ["<C-k>"] = { wincmd = "k", dir = "up" },
  ["<C-l>"] = { wincmd = "l", dir = "right" },
}

for lhs, d in pairs(nav) do
  -- util.pane calls the focus_mru action (defined in the Rex config), which
  -- picks the most recently used pane on that side, like tmux, rather than
  -- Rex's positional choice.
  local to_pane = util.pane(d.dir)
  vim.keymap.set("n", lhs, function()
    local before = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(d.wincmd)
    if vim.api.nvim_get_current_win() == before then
      to_pane()
    end
  end, { desc = "Move focus " .. d.dir })
end
