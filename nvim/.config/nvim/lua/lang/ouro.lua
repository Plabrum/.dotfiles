-- Ouro: the user's own language. Tree-sitter parser + queries, indent/folds,
-- and `ouro lsp` (diagnostics, hover, go-to-def, format on save), all from the
-- checkout's `editors/nvim` module -- see ~/repos/ouro/editors/nvim/README.md.
--
-- Not via nvim-treesitter: the grammar isn't in its registry, and the module
-- registers the parser and queries itself. After pulling grammar changes,
-- rebuild with `make -C ~/repos/ouro/editors/tree-sitter-ouro` and restart.

vim.opt.runtimepath:append(vim.fn.expand("~/repos/ouro/editors/nvim"))
require("ouro").setup()
