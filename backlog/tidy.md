[← Backlog](../BACKLOG.md)

# Tidy `init.lua` and the README

Each one checked against the code, on Neovim 0.13.0.

## Dead or repeated code

- `u` is mapped to `<Nop>`, and later to `:UndotreeToggle`, which wins. Drop the first.
- The `root_markers` given to denols do nothing. nvim-lspconfig's denols sets `root_dir`, and
  Neovim ignores `root_markers` when a `root_dir` is set. That default already attaches only in
  Deno projects (`deno.json`, `deno.jsonc` or `deno.lock`).
- `vim.lsp.config('ocamllsp', {})`, `('html', {})` and `('taplo', {})` change nothing.
  `vim.lsp.enable` does it alone.
- `<C-A-f>` formats, just like `<A-f>`.
- Telescope: each set of `rg` arguments is written twice (the pickers' defaults and `toggles`),
  the `<C-p>` and `<C-f>` keymaps repeat what `make_toggle` does, and `--ignore` is ripgrep's
  default. One function that opens a picker in either mode would serve all four.
- `.gitignore` lists `lazy-lock.json`, left over from before vim.pack.

## Comments that no longer say what the code does

- "Free keys: <C-a> …": `<C-a>` is the code action in LSP buffers, and Telescope's toggle.
- "Trouble (this needs to be configured, just tested how it works)".
- Copied from Leap's README: the commented-out preview filter, and the `[1]` and `[2]` footnote
  marks without their notes.

## The README

- Keys it doesn't list: `L` (diff, with Fugitive), `Ctrl`+`e` (close the buffer), `Ctrl`+`b`
  (buffers), `Space`+`y`/`p`/`P` (system clipboard), `Space`+`a`/`x` (increment, decrement),
  `f`/`F`/`t`/`T` and `gs` (Leap), `Enter`/`Backspace` (repeat a leap), `gR` and
  `Space`+`x` `w`/`d`/`q`/`l` (Trouble), `Space`+`w` `a`/`r`/`l` (workspace folders).
- Commands it doesn't list: `:MkdirWrite`.
- `S` jumps to other windows, not to other buffers.
