-- Rex config migrated from tmux (~/.config/tmux/tmux.conf),
-- Ghostty (~/.config/ghostty/config) and kitty (~/.config/kitty/kitty.conf).

-- tmux: prefix ctrl+a
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })

-- tmux: splits, sessions, reload
rex.bind("ctrl+a>v", "pane.split", { direction = "right" })
rex.bind("ctrl+a>s", "pane.split", { direction = "down" })
rex.bind("ctrl+a>shift+s", "session.switch")
rex.bind("ctrl+a>r", "client.config.reload")
rex.bind("ctrl+a>shift+k", "session.close")
rex.bind("ctrl+a>,", "client.tab.rename")

-- tmux: resize (bind -r), as plain sequences
rex.bind("ctrl+a>h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("ctrl+a>j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("ctrl+a>k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("ctrl+a>l", "pane.resize", { amount = 5, direction = "right" })

-- tmux: repeat mode for bind -r keys (ctrl+a then ctrl+r; enter or escape leaves)
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+a>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("repeat/j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/l", "pane.resize", { amount = 5, direction = "right" })

-- tmux: windows (Rex tabs) and zoom
rex.bind("ctrl+a>c", "client.tab.new")
rex.bind("ctrl+a>n", "client.tab.next")
rex.bind("ctrl+a>p", "client.tab.previous")
rex.bind("ctrl+a>z", "pane.zoom")
for i = 1, 9 do
  rex.bind("ctrl+a>" .. i, "client.tab.goto", { index = i })
end


-- vim-tmux-navigator: ctrl+h/j/k/l moves between panes, but is passed
-- through to vim/nvim/fzf when that's the foreground program.
local terminal = "com.superlogical.terminal"
local passthrough = { vim = true, nvim = true, vi = true, view = true,
                      vimdiff = true, nvimdiff = true, fzf = true }

local function foreground_name()
  local ok, p = pcall(rex.block.call, terminal, "process")
  if not ok or type(p) ~= "table" or not p.foreground then return nil end
  local fg = p.foreground
  local name = (fg.argv0 or fg.name or ""):gsub("^.*/", ""):gsub("^%-", "")
  return name
end

-- Like tmux, when several panes border the focused one on that side, go to the
-- one focused most recently instead of whichever Rex picks by position. Rex
-- doesn't expose focus history, so we stamp panes as we leave and enter them.
-- The stamps live in a file so the app and `rex do` (nvim's side, see
-- ~/.config/nvim/lua/config/navigator.lua) share them.
local mru_path = (os.getenv("HOME") or "") .. "/.cache/rex-focus-mru.json"

local function mru_load()
  local f = io.open(mru_path, "r")
  if not f then return { n = 0, at = {} } end
  local ok, data = pcall(rex.json.decode, f:read("*a"))
  f:close()
  if ok and type(data) == "table" and type(data.at) == "table" then return data end
  return { n = 0, at = {} }
end

local function mru_save(data)
  local f = io.open(mru_path, "w")
  if not f then return end
  f:write(rex.json.encode(data))
  f:close()
end

-- Collect { [block_id] = rect } for the tiled blocks of a layout tree.
local function collect_rects(node, out)
  if not node then return out end
  if node.block_id then
    out[node.block_id] = node.rect
  elseif node.split then
    collect_rects(node.split.before, out)
    collect_rects(node.split.after, out)
  end
  return out
end

local eps = 1e-6

-- Blocks touching `r` on side `dir` and overlapping it along that edge.
local function neighbors(rects, from, dir)
  local r = rects[from]
  local x, y, w, h = r[1], r[2], r[3], r[4]
  local found = {}
  for id, c in pairs(rects) do
    if id ~= from then
      local cx, cy, cw, ch = c[1], c[2], c[3], c[4]
      local touches, overlap
      if dir == "left" or dir == "right" then
        touches = (dir == "right" and math.abs(cx - (x + w)) < eps)
               or (dir == "left" and math.abs((cx + cw) - x) < eps)
        overlap = math.min(y + h, cy + ch) - math.max(y, cy)
      else
        touches = (dir == "down" and math.abs(cy - (y + h)) < eps)
               or (dir == "up" and math.abs((cy + ch) - y) < eps)
        overlap = math.min(x + w, cx + cw) - math.max(x, cx)
      end
      if touches and overlap > eps then table.insert(found, id) end
    end
  end
  return found
end

rex.action{
  name = "focus_mru",
  title = "Focus pane in direction (most recent first)",
  args = { direction = "string" },
  run = function(ctx, args)
    local dir = args.direction
    local view = rex.session.view{ session_id = ctx.session_id }
    local win
    for _, w in ipairs(view and view.windows or {}) do
      if w.window_id == view.active_window_id then win = w end
    end
    local from = win and win.focused_block_id
    local rects = {}
    for _, layer in ipairs(win and win.layers or {}) do
      if layer.kind == "tiled" then collect_rects(layer.layout, rects) end
    end
    -- Zoomed or floating focus: leave it to Rex.
    if not from or not rects[from] or win.tiled_zoomed_block_id then
      rex.session.focus_direction{ session_id = ctx.session_id, direction = dir }
      return
    end

    local mru = mru_load()
    local best, best_at
    for _, id in ipairs(neighbors(rects, from, dir)) do
      local at = mru.at[id] or -1
      if not best or at > best_at then best, best_at = id, at end
    end
    if not best then return end
    if best_at < 0 then
      -- Never visited any of them: use Rex's own choice.
      rex.session.focus_direction{ session_id = ctx.session_id, direction = dir }
      local after = rex.session.view{ session_id = ctx.session_id }
      for _, w in ipairs(after and after.windows or {}) do
        if w.window_id == win.window_id then best = w.focused_block_id end
      end
    else
      rex.session.focus_block{ session_id = ctx.session_id, block_id = best }
    end

    -- Stamp the pane we left and the one we entered; forget old stamps so the
    -- file doesn't grow with closed panes.
    local at = {}
    for id, n in pairs(mru.at) do
      if n > mru.n - 1000 then at[id] = n end
    end
    at[from] = mru.n + 1
    at[best] = mru.n + 2
    mru_save({ n = mru.n + 2, at = at })
  end,
}

for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.action{
    name = "navigate_" .. dir,
    title = "Navigate " .. dir .. " (vim-aware)",
    run = function(ctx, args)
      if passthrough[foreground_name() or ""] then
        rex.client.queue("pane.send_key", { key = "ctrl+" .. key })
      else
        rex.invoke("focus_mru", { direction = dir })
      end
    end,
  }
  rex.bind("ctrl+" .. key, "navigate_" .. dir)
end
