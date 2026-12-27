# Backlog

## Now

1. Owner: [which of nu, zsh, tmux and Ghostty you still use](backlog/cfg-tools.md): cfg has settings for
   each, nothing sets them up, and three items under Later are work on them.

## Later

### nvim

- [`:FixLineEndingsRepo` rewrites files it shouldn't](backlog/fix-line-endings.md): it corrupts
  binary files, ignores `.gitattributes`, and with a subdirectory it rewrites the root's files.
- Light: Require Neovim 0.13 (README, `CLAUDE.md`), before the next item: its `'autoread'` watches
  files, so that item needs no timer and no `:checktime`, only deletions. Tried without vim-autoread
  and the two autocmds: a changed file reloads in 0.1 s, and unsaved edits stay.
- [Reload changed files without losing unsaved edits](backlog/file-reload.md): `load = true`
  sources vim-autoread twice, and the timer it leaves behind replaces unsaved edits.
- Light: Open the `Ctrl`+`j`/`k`/`l` terminals in nu instead of making nu the `'shell'`. nu doesn't
  understand the `'shellpipe'` and `'shellredir'` Neovim gives it, so `:%!sort` replaces the lines
  with nu's error, and `:grep` and `:make` fail.
- [`Ctrl`+`a` in the file and text search should search all files](backlog/telescope-all.md), as the
  README says: it still hides `target/`, `node_modules/`, `Cargo.lock` and pictures. Without it,
  folders like `src/build-target/` are hidden too.
- `:Build` and `:Run` save only the current file, so with edits in two files, cargo runs the old text
  of the other. Call `save_all`, in place of `save_current_file`, which nothing else uses.
- Light: Two language server settings are never read. rust-analyzer's `bindingModeHints` and
  `closureCaptureHints` take `enable`, not `enabled`, and denols takes `unstable` under
  `settings.deno`, not in `init_options`: only there does it format `.svelte` files. Both tried.
- Replace the undotree plugin (1,571 lines) with `nvim.undotree`, which comes with Neovim:
  `packadd`, and `u` for `:Undotree`. It has no diff panel, and moving in it undoes and redoes as you
  go. Tried on 0.12.7 and 0.13.0.
- [Tests, and CI that starts the config](backlog/tests.md), as a shared forge workflow that
  t-lang.nvim can call too.
- Light: [Tidy `init.lua` and the README](backlog/tidy.md): dead keymaps and settings, stale
  comments, Telescope's repeated code, and keys the README misses.
- Drop plenary.nvim, which is no longer maintained, once telescope's `next` branch (no plenary,
  Neovim 0.13) reaches its `master`.

### cfg

- In Windows PowerShell, text piped from one program to another loses its accents, so
  `git log | grep Kurčák` finds nothing. In cfg's `powershell/profile.ps1`, set
  `[Console]::OutputEncoding` and `$OutputEncoding` to `[Text.UTF8Encoding]::new($false)`: it takes both.
  And say above the PATH's lines that `grep` comes from there too, not only what the YubiKey needs.
  Tried in PowerShell 7.7 on Linux, set to 5.1's encodings; not in 5.1, which only the PC has.
- Light: With cfg's `git/config`, a branch pushed with a plain `git push` gets no upstream: `git pull` on
  it fails, and `git-cleanup.nu` doesn't find it once it's merged. Add `push.autoSetupRemote = true`, and
  `branch.autoSetupMerge = simple` for a branch made from `origin/main`. Tried: with both, each works.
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

- A second review of cfg, which left three findings: two under Later, and one for the owner under Now
- `grep` in PowerShell reads what's piped to it: it's Git's own now, not a function around `rg` (cfg#3)
- A second review of nvim, which left five findings under Later
- A review of cfg, which left five findings under Later
- A review of nvim, which left five findings under Later
- Replace git-conflict.nvim with a conflict module of our own, same keys (#9, #10)
- Show diagnostic messages at the end of their line, the most severe first (#8)
- Completion as you type from the language server, with `'autocomplete'` (#7)
- Remove kulala.nvim (#6)
- Fix Ctrl+S, Treesitter highlighting and broken keys; drop four plugins, update the rest (#5)
