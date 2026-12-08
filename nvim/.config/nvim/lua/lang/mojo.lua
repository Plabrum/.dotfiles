-- Mojo: tree-sitter grammar, mojo-lsp-server, `mojo format` on save.
--
-- The toolchain isn't from mason: it's the `mojo` PyPI package, installed with
--   uv tool install mojo --with-executables-from mojo-compiler
-- which puts `mojo` and `mojo-lsp-server` in ~/.local/bin. Upgrade with
-- `uv tool upgrade mojo`.
--
-- Neovim already knows the `mojo` filetype (`.mojo`, `.🔥`) and nvim-lspconfig
-- ships the `mojo` server config, so this only has to add the parser.

local lsp = require("config.lsp")
local format = require("config.format")

-- nvim-treesitter has no Mojo parser, so register lsh/tree-sitter-mojo (the
-- grammar Zed and Helix use) as a custom one. Pinned: bump `revision` and run
-- `:TSUpdate mojo` to pick up grammar changes. Its `queries/` are written for
-- Zed/Helix; highlights, injections and locals use the same capture names as
-- Neovim, the others are ignored or overridden below.
local function register_parser()
  require("nvim-treesitter.parsers").mojo = {
    install_info = {
      url = "https://github.com/lsh/tree-sitter-mojo",
      revision = "25d997674f83f082a0e39e67396e8a72a5388115",
      queries = "queries",
    },
  }
end
vim.api.nvim_create_autocmd("User", {
  group = vim.api.nvim_create_augroup("slim-mojo-parser", { clear = true }),
  pattern = "TSUpdate",
  callback = register_parser,
})
register_parser()
require("nvim-treesitter").install({ "mojo" })

-- The grammar's indents.scm uses Zed's captures (`@indent`/`@end`), which
-- nvim-treesitter's indentexpr doesn't understand. `config.treesitter` switches
-- to that indentexpr whenever an indents query exists, so put back Neovim's
-- built-in one (indent/mojo.vim is just the Python indenter). Defined after
-- `config.treesitter`'s FileType autocmd, so it runs after it.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("slim-mojo-indent", { clear = true }),
  pattern = "mojo",
  callback = function(args)
    vim.bo[args.buf].indentexpr = "python#GetIndent(v:lnum)"
  end,
})

lsp.servers.mojo = {}
lsp.mason_ignore.mojo = true

format.formatters_by_ft.mojo = { "mojo_format" }
