# Backlog

## Now

## Later

- [`:FixLineEndingsRepo` rewrites files it shouldn't](backlog/fix-line-endings.md): it corrupts
  binary files, ignores `.gitattributes`, and with a subdirectory it rewrites the root's files.
- [Reload changed files without losing unsaved edits](backlog/file-reload.md): `load = true`
  sources vim-autoread twice, and the timer it leaves behind replaces unsaved edits.
- Light: Open the `Ctrl`+`j`/`k`/`l` terminals in nu instead of making nu the `'shell'`. nu doesn't
  understand the `'shellpipe'` and `'shellredir'` Neovim gives it, so `:%!sort` replaces the lines
  with nu's error, and `:grep` and `:make` fail.
- [Tests, and CI that starts the config](backlog/tests.md), as a shared forge workflow that
  t-lang.nvim can call too.
- Light: [Tidy `init.lua` and the README](backlog/tidy.md): dead keymaps and settings, stale
  comments, Telescope's repeated code, and keys the README misses.
- Drop plenary.nvim, which is no longer maintained, once telescope's `next` branch (no plenary,
  Neovim 0.13) reaches its `master`.

## Done

- A review of nvim, which left five findings under Later
- Replace git-conflict.nvim with a conflict module of our own, same keys (#9, #10)
- Show diagnostic messages at the end of their line, the most severe first (#8)
- Completion as you type from the language server, with `'autocomplete'` (#7)
- Remove kulala.nvim (#6)
- Fix Ctrl+S, Treesitter highlighting and broken keys; drop four plugins, update the rest (#5)
