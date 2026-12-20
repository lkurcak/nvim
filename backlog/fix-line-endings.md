[← Backlog](../BACKLOG.md)

# `:FixLineEndingsRepo` rewrites files it shouldn't

`:FixLineEndingsRepo` opens every tracked file that has a carriage return or trailing
whitespace, strips both, and writes it back. Run on a scratch repo with Neovim 0.13.0 (the
script below), it:

- corrupted a PNG that `.gitattributes` marks `binary`: 26 bytes before, 23 after. Any binary
  file with a `\r` byte, or a space or tab before a `\n` byte, gets rewritten.
- turned `run.bat`, which `.gitattributes` gives `eol=crlf`, into LF.
- removed the two trailing spaces of a Markdown hard line break. This repo's own
  `.editorconfig` keeps trailing whitespace in `*.md`.
- given a subdirectory (`:FixLineEndingsRepo sub`), rewrote the repo root's `same.txt` instead
  of `sub/same.txt`, and counted `sub/only.txt` as an error. `git -C sub ls-files` prints paths
  relative to `sub`, and the command joins them to the repo's root.

`:FixLineEndings`, for the current buffer, strips Markdown hard breaks the same way. The README
says both commands convert line endings, but not that they also trim whitespace.

## To do

- Join the paths `ls-files` prints to the directory it ran in, or pass `--full-name` and join
  them to the root.
- Skip what Git doesn't treat as text: `git ls-files --eol` prints `i/-text` for a binary file,
  and the file's attributes after `attr/`. Leave the line endings of `eol=crlf` files alone.
- Trim trailing whitespace only where `.editorconfig` allows it, and never in Markdown.
- Run `git` with an argument list, not a string, so the command doesn't go through `'shell'`.
- Say in the README that both commands trim trailing whitespace.

## The scratch repo

```sh
mkdir -p fixrepo/sub && cd fixrepo && git init -q
printf '\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR \n\x00\x01\x02 \x03\t\n\xff' > image.png
printf 'line one  \nline two\n' > notes.md
printf '@echo off\r\necho hi\r\n' > run.bat
printf '*.bat text eol=crlf\n*.png binary\n' > .gitattributes
printf 'root file  \n' > same.txt
printf 'sub file\r\n' > sub/same.txt
printf 'only in sub  \n' > sub/only.txt
git add -A && git commit -qm init
```

After `:FixLineEndingsRepo`, `git status` should show only `same.txt`, `sub/same.txt` and
`sub/only.txt` as changed. After a `git checkout .` and then `:FixLineEndingsRepo sub`, only
`sub/same.txt` and `sub/only.txt` should be.
