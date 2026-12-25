[← Backlog](../BACKLOG.md)

# cfg's nu scripts: fix `git-cleanup.nu`, delete the other two

Each was run on nu 0.118.0 in scratch repos.

## `git-cleanup.nu`

It deletes local branches whose remote branch is gone, once it has seen that their work is in the
base. That check is wrong:

- A squash-merged branch of two or more commits counts as unmerged, though the comment at the top
  says squash merges are handled. `git cherry` compares commit by commit, and the squash matches
  none of them. Compare one commit that holds the whole branch instead. This prints `-` for a
  merged branch, even after the base has changed the same file again:

  ```sh
  git cherry origin/main $(git commit-tree "$branch^{tree}" -p $(git merge-base origin/main $branch) -m x)
  ```

- It fetches, then compares with the local `main`, so whatever was merged since the last pull
  counts as unmerged too. Compare with `origin/HEAD`, which also does for a repo whose default
  branch isn't `main`.
- With a base that doesn't exist, every branch gets "-1 unique commits", and `--force` deletes them
  all. Stop before that instead.
- `--yes` says it skips the prompts, but still asks about each branch it takes for unmerged. Have
  it list those and leave them.
- The log and the diff it shows are against `main`, whatever `--base` says.
- The line about `--force` lacks its `$`, so it prints `(ansi red)` as text.
- `str downcase` is deprecated and will be removed: it's `str lowercase` now.

It deletes with `-D` and has no test, so try it on a scratch repo: a bare remote, a clone with a
branch of one commit, one of two and one not merged, and a second clone that squash-merges the
first two and deletes them on the remote. Without a pull, `--yes` should delete those two and keep
the third.

## `delete-merged-branches.nu`: delete

It deletes nothing any more: it reads the wrong column of `git branch -vv`, and stops at
`branch '' not found`. Its `git branch -d` would refuse a squash-merged branch anyway.

## `convert_line_endings.nu`: delete

`:FixLineEndingsRepo` in the Neovim config does the same job, and has
[an item of its own](fix-line-endings.md). This one goes through everything in the folder by file
extension, so it also rewrote a file inside `.git`, one that `.gitignore` leaves out, and one that
`.gitattributes` gives `eol=crlf`. At the first file that isn't UTF-8, it stops with an error and
leaves the rest unconverted.
