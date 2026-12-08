# Backlog

## Now

## Later

- Completion as you type, with Neovim 0.12's `'autocomplete'` and the LSP as a source. Today it
  is only `Ctrl+X Ctrl+O`.
- Show diagnostic messages in the buffer (`virtual_text` or `virtual_lines`), which Neovim has
  not done by default since 0.11.
- Replace git-conflict.nvim: unmaintained since December 2024, and it calls APIs that Neovim 0.12
  deprecates (`vim.highlight`, `vim.validate` with a table) and Neovim 1.0 removes.
- Drop plenary.nvim, which is no longer maintained, once telescope's `next` branch (no plenary,
  Neovim 0.13) reaches its `master`.

## Done

- Remove kulala.nvim (#6)
- Fix Ctrl+S, Treesitter highlighting and broken keys; drop four plugins, update the rest (#5)
