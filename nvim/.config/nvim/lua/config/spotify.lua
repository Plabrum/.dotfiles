-- spotify_player as a full-screen floating TUI, same float as lazygit and tt.
--
-- Unlike those, it's pinned to `$HOME` so there's exactly one instance per
-- Neovim no matter which project you're in -- `<leader>as` from any buffer
-- brings back the same player rather than spawning a second one.

local util = require("config.util")

---Toggle spotify_player filling the whole editor.
---@return nil
local function spotify()
  util.float_tui("spotify_player", { cwd = vim.env.HOME })
end

vim.keymap.set("n", "<leader>as", spotify, { desc = "[S]potify (floating)" })

return { spotify = spotify }
