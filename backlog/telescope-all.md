[← Backlog](../BACKLOG.md)

# `Ctrl`+`a` in the file and text search should search all files

`Ctrl`+`a` in Telescope's file search (`Ctrl`+`p`) and text search (`Ctrl`+`f`) turns on `[ALL]`,
which passes `--no-ignore --hidden` to ripgrep. Telescope then drops whatever matches
`file_ignore_patterns` from what ripgrep finds, in this mode too. In a scratch folder on Neovim
0.13.0, `[ALL]` left out `target/built.txt`, `node_modules/x/i.js` and `Cargo.lock`, from both
searches.

The patterns are Lua patterns that match anywhere in the path, so `target/` also matches
`src/build-target/lib.rs`. That file is missing from both modes, though Git tracks it.

## To do

- In `[ALL]`, pass `file_ignore_patterns = { '^%.git/' }`, which replaces the list in `defaults`.
- In `defaults`, anchor the two folders: `'^target/', '/target/'`, and the same for `node_modules/`.

With both, tried in a scratch copy of the config, `[ALL]` found every file outside `.git/`, and the
usual mode found `src/build-target/lib.rs` but still neither `target/` nor `node_modules/`.

It's the same code as the Telescope part of [the tidy item](tidy.md), so whichever comes second
should build on the first.
