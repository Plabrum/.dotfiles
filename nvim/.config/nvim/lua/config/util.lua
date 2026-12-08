-- Shared helpers used across `config.*` modules.
--
-- This module is pure Lua with no plugin dependencies, so `init.lua` can
-- require it before the first `vim.pack.add()` call.

local M = {}

---Expand a `owner/repo` shorthand into a full GitHub URL for `vim.pack.add()`.
---@param repo string
---@return string
function M.gh(repo)
  return "https://github.com/" .. repo
end

local pack_group = vim.api.nvim_create_augroup("slim-pack", { clear = true })

---Run `callback` when a plugin is installed/updated by `vim.pack`.
---
---Build hooks (e.g. `:TSUpdate` after nvim-treesitter changes) need the plugin
---on the runtimepath before they can run -- `ev.data.active` is false when the
---plugin was installed during this session but not yet sourced, hence the
---`packadd`. See `:h vim.pack-events`.
---
---@param plugin_name string as it appears in `ev.data.spec.name`
---@param kinds string[] which `ev.data.kind` values to react to, e.g. `{ "install", "update" }`
---@param callback fun(data: table)
---@param desc string
function M.on_packchanged(plugin_name, kinds, callback, desc)
  vim.api.nvim_create_autocmd("PackChanged", {
    group = pack_group,
    desc = desc,
    callback = function(ev)
      if ev.data.spec.name ~= plugin_name or not vim.tbl_contains(kinds, ev.data.kind) then
        return
      end
      if not ev.data.active then
        vim.cmd.packadd(plugin_name)
      end
      callback(ev.data)
    end,
  })
end

---Focus the tmux or Rex pane in one direction, for use inside a floating TUI terminal.
---
---Without these, `<C-hjkl>` is dead in the float: the multiplexer sees nvim on
---the pane and forwards the key instead of switching panes itself, and the
---mappings in `config.rex` and `config.tmux` are normal-mode only.
---@param dir "left"|"down"|"up"|"right"
---@return fun(): nil
function M.pane(dir)
  return function()
    if vim.env.REX_BLOCK ~= nil and vim.env.TMUX == nil then
      vim.system({ "rex", "do", "focus_mru", "direction=" .. dir })
    else
      local flag = { left = "-L", down = "-D", up = "-U", right = "-R" }
      vim.system({ "tmux", "select-pane", flag[dir] })
    end
  end
end

---Window options for a TUI filling the whole editor: borderless full-screen
---float with tmux/Rex-aware `<C-hjkl>`. Shared by lazygit, tt, spotify_player, ...
---@return table snacks `win` options
function M.float_tui_win()
  return {
    position = "float",
    width = 0,
    height = 0,
    backdrop = false,
    border = "none",
    -- snacks paints floats with NormalFloat, which colorschemes like sonokai
    -- make a lighter grey than Normal. A full-screen TUI should look the same
    -- here as it does in a plain terminal, so give it the editor background.
    wo = { winhighlight = "Normal:Normal,NormalNC:Normal" },
    keys = {
      nav_h = { "<C-h>", M.pane("left"), mode = { "n", "t" }, desc = "Pane left" },
      nav_j = { "<C-j>", M.pane("down"), mode = { "n", "t" }, desc = "Pane down" },
      nav_k = { "<C-k>", M.pane("up"), mode = { "n", "t" }, desc = "Pane up" },
      nav_l = { "<C-l>", M.pane("right"), mode = { "n", "t" }, desc = "Pane right" },
    },
  }
end

---Toggle `cmd` as a full-screen floating TUI.
---
---snacks caches the terminal per (cmd, cwd), so toggling again returns to the
---same running process instead of respawning it. Pass `cwd` to pin a single
---global instance (e.g. a music player) rather than one per project.
---
---Only touches `Snacks` when called, so this module stays loadable before any
---plugin is installed.
---@param cmd string|string[]
---@param opts? { cwd?: string }
---@return nil
function M.float_tui(cmd, opts)
  opts = opts or {}
  Snacks.terminal.toggle(cmd, { cwd = opts.cwd, win = M.float_tui_win() })
end

return M
