[← Backlog](../BACKLOG.md)

# Tests, and CI that starts the config

Nothing checks a change here except the pull request's title. The startup check in `CLAUDE.md`
(start Neovim headless with its own data directories, expect no messages) is run by hand. The
code that edits files has no tests: `lua/config/conflict.lua` and the line-ending commands. This
review found `:FixLineEndingsRepo` corrupting binary files, which a test would have caught.

## To do

- `tests/`, run with `nvim -l` or headless, failing on any error:
  - conflict.lua: finding conflicts with and without a diff3 base; `co`, `ct`, `cb` and `c0`
    under the cursor and over a visual selection of two conflicts; `]x` and `[x` with a count,
    and wrapping around; the keys going away once the last conflict is resolved, and coming
    back on undo.
  - The line-ending commands, once they're fixed: binary files and `eol=crlf` files untouched,
    Markdown hard breaks kept, a subdirectory argument touching only its own files.
- A workflow that installs Neovim 0.12 (the oldest the README supports) and the stable release,
  starts the config from its lockfile in scratch data directories, fails on any message, and
  runs `tests/`.

t-lang.nvim, also Lua for Neovim, has no CI either, so this workflow belongs in forge, as a
shared `nvim-ci.yml` beside `rust-ci.yml` and `t-ci.yml` that both repos call. If it lives in
this repo instead, list it under `own_workflows` in forge-config's `[repos.nvim]`, or forge
reports it. Both repos are public, so it bills no minutes.
