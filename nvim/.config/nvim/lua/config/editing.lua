-- Text manipulation: textobjects, surround, comments, pairs, yank/paste,
-- increment/decrement, and buffer removal.

local util = require("config.util")

-- ============================================================
-- MINI TEXT EDITING
-- ============================================================

require("mini.ai").setup({ n_lines = 500 })

-- `gs`-prefixed so `s`/`S` stay free for flash (see `config.nav`).
require("mini.surround").setup({
  mappings = {
    add = "gsa",
    delete = "gsd",
    find = "gsf",
    find_left = "gsF",
    highlight = "gsh",
    replace = "gsr",
    update_n_lines = "gsn",
  },
})

require("mini.comment").setup({}) -- gcc / gc / gb, same as LazyVim's mini-comment extra

-- Visual-mode `gcc` alias for `gc`. Both LazyVim and mini.comment only comment a
-- selection with `gc` (the selection already stands in for the line `gcc` picks
-- in normal mode), but muscle memory reaches for `gcc` -- so forward it to `gc`.
-- Cost: bare visual `gc` now waits `timeoutlen` to see if a third `c` follows.
vim.keymap.set("x", "gcc", "gc", { remap = true, desc = "Comment selection (gcc alias)" })

-- Autopairs. `modes.command` also pairs in the `:` command line. The insert-mode
-- <CR>/<BS> pair handling is driven from `config.completion` (mini.keymap's
-- map_multistep) so it coexists with completion: <CR> accepts a completion when
-- the menu is open and expands the pair otherwise.
require("mini.pairs").setup({ modes = { insert = true, command = true, terminal = false } })

-- Animated indent-scope guide + `[i`/`]i` motions and `ii`/`ai` textobjects.
require("mini.indentscope").setup({})

-- Move text with Alt+hjkl: the current line in Normal mode, the selection in
-- Visual mode, re-indenting as it goes. Defaults are already `<M-hjkl>`, which
-- is what LazyVim's mini-move extra uses too (it passes `opts = {}`), so this
-- matches the behaviour you already have there.
--
-- On macOS this only reaches Neovim if the terminal sends Option as Alt --
-- ghostty's `macos-option-as-alt` (currently `left`, so left Option only).
require("mini.move").setup({})

-- Delete a buffer without closing its window/split (plain `:bdelete` collapses
-- the layout).
require("mini.bufremove").setup({})
vim.keymap.set("n", "<leader>bd", function()
  require("mini.bufremove").delete()
end, { desc = "Delete buffer (keep window)" })

-- LazyVim's "Delete Other Buffers". Goes through mini.bufremove like `<leader>bd`,
-- so a modified buffer prompts instead of being dropped.
vim.keymap.set("n", "<leader>bo", function()
  local current = vim.api.nvim_get_current_buf()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if buf ~= current and vim.bo[buf].buflisted then
      require("mini.bufremove").delete(buf)
    end
  end
end, { desc = "Delete other buffers" })

-- ============================================================
-- YANKY (better yank/paste: history ring, put-after-selection, clipboard sync)
-- ============================================================

vim.pack.add({ util.gh("gbprod/yanky.nvim") })
require("yanky").setup({
  system_clipboard = { sync_with_ring = not vim.env.SSH_CONNECTION },
  highlight = { timer = 150 },
})

vim.keymap.set({ "n", "x" }, "y", "<Plug>(YankyYank)", { desc = "Yank Text" })
vim.keymap.set({ "n", "x" }, "p", "<Plug>(YankyPutAfter)", { desc = "Put Text After Cursor" })
vim.keymap.set({ "n", "x" }, "P", "<Plug>(YankyPutBefore)", { desc = "Put Text Before Cursor" })
vim.keymap.set({ "n", "x" }, "gp", "<Plug>(YankyGPutAfter)", { desc = "Put Text After Selection" })
vim.keymap.set({ "n", "x" }, "gP", "<Plug>(YankyGPutBefore)", { desc = "Put Text Before Selection" })

-- The rest of LazyVim's yanky extra: linewise puts that match the current
-- indent (`]p`/`[p`), puts that shift the pasted lines (`>p`/`<p`), and puts
-- that run the text through `=` first (`=p`).
for _, m in ipairs({
  { "]p", "YankyPutIndentAfterLinewise", "Put Indented After Cursor (Linewise)" },
  { "[p", "YankyPutIndentBeforeLinewise", "Put Indented Before Cursor (Linewise)" },
  { "]P", "YankyPutIndentAfterLinewise", "Put Indented After Cursor (Linewise)" },
  { "[P", "YankyPutIndentBeforeLinewise", "Put Indented Before Cursor (Linewise)" },
  { ">p", "YankyPutIndentAfterShiftRight", "Put and Indent Right" },
  { "<p", "YankyPutIndentAfterShiftLeft", "Put and Indent Left" },
  { ">P", "YankyPutIndentBeforeShiftRight", "Put Before and Indent Right" },
  { "<P", "YankyPutIndentBeforeShiftLeft", "Put Before and Indent Left" },
  { "=p", "YankyPutAfterFilter", "Put After Applying a Filter" },
  { "=P", "YankyPutBeforeFilter", "Put Before Applying a Filter" },
}) do
  vim.keymap.set("n", m[1], "<Plug>(" .. m[2] .. ")", { desc = m[3] })
end

-- Replace text with the register instead of deleting-then-pasting, without
-- clobbering the register. `on_substitute` feeds replaced text into yanky's ring
-- (so it must come after yanky's setup above).
vim.pack.add({ util.gh("gbprod/substitute.nvim") })
local substitute = require("substitute")
substitute.setup({ on_substitute = require("yanky.integration").substitute() })

-- `r` in operator-pending mode stays flash's remote (see `config.nav`); these are
-- normal/visual only. `R` here is normal mode, so it doesn't collide with
-- flash's `{o, x}` `R`.
vim.keymap.set("n", "r", substitute.operator, { desc = "Substitute with motion" })
vim.keymap.set("n", "rr", substitute.line, { desc = "Substitute line" })
vim.keymap.set("n", "R", substitute.eol, { desc = "Substitute to end of line" })
vim.keymap.set("x", "r", substitute.visual, { desc = "Substitute selection" })

vim.keymap.set("n", "[y", "<Plug>(YankyCycleForward)", { desc = "Cycle Forward Through Yank History" })
vim.keymap.set("n", "]y", "<Plug>(YankyCycleBackward)", { desc = "Cycle Backward Through Yank History" })
vim.keymap.set({ "n", "x" }, "<leader>p", "<cmd>YankyRingHistory<CR>", { desc = "Open Yank History" })

-- ============================================================
-- ILLUMINATE (highlight other references to the word under the cursor)
-- ============================================================

vim.pack.add({ util.gh("RRethy/vim-illuminate") })
require("illuminate").configure({})

---@param buffer integer? buffer to map in, or nil for global
local function map_references(buffer)
  for key, dir in pairs({ ["]]"] = "next", ["[["] = "prev" }) do
    vim.keymap.set("n", key, function()
      require("illuminate")["goto_" .. dir .. "_reference"](false)
    end, { desc = dir == "next" and "Next Reference" or "Prev Reference", buffer = buffer })
  end
end

map_references()

-- Several ftplugins (lua, python, ...) set their own buffer-local `]]`/`[[`,
-- which would shadow the global mappings above -- so re-map per buffer.
vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    map_references(ev.buf)
  end,
})

-- ============================================================
-- DIAL (smarter increment/decrement: dates, booleans, semver, etc.)
-- ============================================================

vim.pack.add({ util.gh("monaqa/dial.nvim") })
local augend = require("dial.augend")
require("dial.config").augends:register_group({
  default = {
    augend.integer.alias.decimal,
    augend.integer.alias.hex,
    augend.date.alias["%Y/%m/%d"],
    augend.constant.alias.bool,
    augend.semver.alias.semver,
    augend.constant.new({ elements = { "and", "or" } }),
  },
})
vim.keymap.set("n", "<C-a>", function()
  require("dial.map").manipulate("increment", "normal")
end, { desc = "Increment" })
vim.keymap.set("n", "<C-x>", function()
  require("dial.map").manipulate("decrement", "normal")
end, { desc = "Decrement" })
vim.keymap.set("v", "<C-a>", function()
  require("dial.map").manipulate("increment", "visual")
end, { desc = "Increment" })
vim.keymap.set("v", "<C-x>", function()
  require("dial.map").manipulate("decrement", "visual")
end, { desc = "Decrement" })
