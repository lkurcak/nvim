[← Backlog](../BACKLOG.md)

# Reload changed files without losing unsaved edits

Four things in `init.lua` reload a file that changed on disk:

1. `vim.opt.autoread = true`.
2. vim-autoread, a Vim plugin last changed in 2023. At `VimEnter` it turns `'autoread'` on,
   runs `:checktime` on `BufEnter`, `CursorHold` and every cursor move, and starts a 500 ms
   timer that runs `:checktime`.
3. `:checktime` on `FocusGained` and `BufEnter` (added 2026-04-21).
4. A `FileChangedShell` autocmd that always reloads ("always reload", 2026-05-15).

`vim.pack.add` is called with `load = true` while `init.lua` runs. That sources each plugin's
`plugin/` files right away, and Neovim's load-plugins step sources them again. vim.pack defaults
to `false` during `init.lua` for that reason. For the other plugins, the second sourcing is
harmless: no other autocmd ends up registered twice. vim-autoread has no load guard, though, so
its `VimEnter` hook is registered twice. The first run turns watching on, and the second toggles
it off. After startup, on 0.12.7 and 0.13.0:

- `'autoread'` is off, set by vim-autoread's `set noautoread`;
- its autocmds are gone;
- its 500 ms timer is still running, because the second run doesn't stop it.

Together with the always-reload autocmd, that timer replaces a buffer's unsaved edits with the
file on disk within half a second. Tested headless: an edit made in the buffer was gone 2 s
after the file was written, and `'modified'` was off. Only undo (`Ctrl`+`Z`) brings it back.
With the timer stopped, the edit stayed.

Dropping `load = true` alone (tried in a scratch copy of the config) still starts without
messages, and vim-autoread then works as intended. The always-reload autocmd still replaces
unsaved edits, though.

The history suggests how this came about. vim-autoread came in under lazy.nvim (2025-12-12).
The move to vim.pack (2026-03-31) started sourcing it twice, which turned `'autoread'` off, so an
outside change probably prompted even in a buffer without edits. The `:checktime` autocmds and
"always reload" came after that.

## To do

- Drop `load = true` from `vim.pack.add`, and check that every plugin still works.
- Drop vim-autoread. Keep the `:checktime` autocmds, and add a timer beside them (once a second
  is plenty), so files still reload while Neovim isn't focused, as when an agent edits them.
- Narrow the `FileChangedShell` autocmd, or drop it. With `'autoread'` on, Neovim reloads a
  buffer without edits by itself, and asks (W12) before replacing one with edits. This undoes
  part of "always reload", so say so in the pull request, and the owner can put it back.
