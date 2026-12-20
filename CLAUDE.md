# Notes for agents

This is the owner's Neovim config: Neovim 0.12+, with plugins managed by `vim.pack`.
`~/.config/nvim` is a checkout of this repo.

## Branches

- `main` is the public config. Changes reach it through a pull request, which is squash-merged.
  CI requires the title to be a Conventional Commit, such as `fix: …` or `feat: …`.
- `t-lang` is `main` plus [t-lang.nvim](https://github.com/lkurcak/t-lang.nvim), which adds
  support for the owner's language, T, and its entry in `nvim-pack-lock.json`.
  `~/.config/nvim` runs this branch.
- Once a change is on `main`, merge `main` into `t-lang` and push it. That needs no pull request;
  don't rebase or force-push it. If the lockfile conflicts, take `main`'s side and keep the
  `t-lang.nvim` entry.

## Deploying

The live config is the `t-lang` checkout in `~/.config/nvim`, so updating that checkout is the
deploy. Then sync the installed plugins to the lockfile and check that Neovim starts without
messages:

```sh
nvim --headless -c 'lua vim.pack.update(nil, { target = "lockfile", force = true })' -c 'qa'
nvim --headless -c 'lua print(vim.fn.execute("messages"))' -c 'qa'
```

A plugin removed from `init.lua` stays on disk until `vim.pack.del({ 'name' })` deletes it, and
until then Neovim writes it back into the lockfile. So when a change removes a plugin, run that
in the scratch data directories before testing it, and in the live config when deploying it.

## Testing a change

Don't test in the live config. Check the branch out in a worktree, and run Neovim on it with its
own data directories, so plugins install fresh from its lockfile:

```sh
T=/path/to/scratch
mkdir -p $T/config && ln -sfn /path/to/worktree $T/config/nvim
XDG_CONFIG_HOME=$T/config XDG_DATA_HOME=$T/data XDG_STATE_HOME=$T/state XDG_CACHE_HOME=$T/cache \
    nvim --headless -c 'lua print(vim.fn.execute("messages"))' -c 'qa'
```

`vim.pack.update(nil, { force = true })`, run the same way, updates plugins and rewrites the
worktree's lockfile.

## Backlog

What's next is tracked in `BACKLOG.md` at the repo root. It's shown as it stands on the
default branch, so it has to be true there.

- Sections: a `# Backlog` title, then `## Now` (one ordered list, in order), `## Later`,
  `## Done`. Later may be grouped under `###` headings; Now may not. Every item under Now
  is numbered `1.`, so that adding or removing one doesn't renumber the rest.
- An item is one list item of a line or two, and something that can be finished. If it needs
  more, it links to a details file as a plain Markdown link
  (`1. [Jump and fast fall](backlog/jump.md)`), deleted when the item is done. A details
  file starts with a link back, `[← Backlog](../BACKLOG.md)`, above its title. A standing
  practice (read the feedback first, audit the data) isn't an item: it goes in the repo's
  `CLAUDE.md`.
- An item that can't start before a date starts with it: "From 17 Dec: …". An item only the
  owner can do (a decision, a key, a setting on their account) starts with "Owner:".
- An item for the strongest model, as it's long, hard or read by others (a design, a book),
  starts with "Deep:"; a routine one (a pin bump, a rename), with "Light:". The rest take the
  default. A date goes first: "From 3 Jan: Deep: …". Which model and effort each means is
  agents' to say, in one place: no backlog names a model.
- Keep it current: move what you finished to Done in the same change, and put new ideas
  under Later instead of leaving them in the chat. Don't invent items.
- Done is newest first, a line each. It keeps about the last ten; git has the rest. A line
  needs no number for the pull request it goes in with (`git blame` finds that one), so don't
  guess it; name others that exist already, like another repo's (`(forge#59)`).
- Name an item by its words or its details file, not by its number: numbers shift when an
  item above it is done. Told a number, say the item's title back before you start.
- On "go", read `BACKLOG.md` and continue with the first item under Now that you can do:
  not the owner's, and not one still waiting for its date. Tell the owner which of theirs
  are waiting.

## Decisions

- T support stays off `main`, on the `t-lang` branch.
- No HTTP client: the owner doesn't send HTTP requests from Neovim (kulala.nvim was removed).
