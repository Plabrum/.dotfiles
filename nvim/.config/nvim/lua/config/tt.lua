-- The `tt` task tracker as a full-screen floating TUI, mirroring the lazygit
-- float in `config.git`: same snacks terminal, same tmux/Rex-aware `<C-hjkl>`, same
-- per-cwd caching so the key resumes the running app rather than respawning it.
-- `tt` is the uv-tool binary on $PATH (see the task-tracker repo); bare `tt`
-- with no subcommand is the TUI, and it opens on the cwd's project.

local util = require("config.util")

---Toggle the tt TUI filling the whole editor.
---
---Cached per cwd, so the float tracks whichever repo you're editing, the way
---the lazygit float does.
---@return nil
local function tt()
  util.float_tui("tt")
end

vim.keymap.set("n", "<leader>tt", tt, { desc = "tt task tracker (floating)" })

return { tt = tt }
