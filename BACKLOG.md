# Backlog

## Now

## Later

### nvim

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

### cfg

- Light: `grep` in cfg's `powershell/profile.ps1` ignores what's piped to it and searches the current
  folder instead: `'a needle' | grep needle` finds nothing of it. `Set-Alias grep rg`, in place of
  the function, does both; tried in PowerShell 7.7 on Linux.
- [cfg's nu scripts](backlog/cfg-nu-scripts.md): `git-cleanup.nu` takes squash-merged branches for
  unmerged ones. The other two are to delete: one no longer runs, one rewrites files it shouldn't.
- Light: Delete cfg's `alacritty.yml` and `windows/`: no repo mentions them, and Alacritty
  isn't among the PC's apps. The first is 911 lines, of which four set anything, in the YAML that
  Alacritty has deprecated. The others are a shortcut to it that needs Visual Studio 2022, and
  `rl.bat`, which runs `wmic`, gone from Windows 11 since August.
- Light: [`git bd` in cfg, in half the lines](backlog/cfg-git-bd.md): Git counts ahead and behind by
  itself now, in one pass, not in several processes for each branch.
- Make files of the settings that cfg's README still has as text to paste (zsh, nu, Ghostty), each
  included by the tool's own config, as git's and PowerShell's are since cfg#2. Then have agents'
  `setup.sh` add zsh's line on Linux, which gets none of them now.

## Done

- A review of cfg, which left five findings under Later
- A review of nvim, which left five findings under Later
- Replace git-conflict.nvim with a conflict module of our own, same keys (#9, #10)
- Show diagnostic messages at the end of their line, the most severe first (#8)
- Completion as you type from the language server, with `'autocomplete'` (#7)
- Remove kulala.nvim (#6)
- Fix Ctrl+S, Treesitter highlighting and broken keys; drop four plugins, update the rest (#5)
