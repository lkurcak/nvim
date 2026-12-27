[← Backlog](../BACKLOG.md)

# Which of these do you still use: nu, zsh, tmux, Ghostty?

cfg has settings for all four, but nothing puts them on a machine: tmux's are a file to copy by hand
(`.tmux.conf`), and the rest is text in the README to paste. agents' `setup.sh`, which sets up a PC, takes
git's and PowerShell's settings from cfg, and installs none of the four. On Windows, what it installs is
what the PC had on 22 Dec: the terminals there are Warp and Windows Terminal.

You may have them some other way, or on a machine that isn't in agents. No session can see that, and
three items under Later are work on them. What you keep gets that work. The rest is deleted from cfg,
and git has it if you want it back.

## Options

Choose any.

1. **Keep nu.** Then `git-cleanup.nu` gets fixed, the README's settings become a file, and Neovim opens
   its terminals in nu without making it the `'shell'`. Without it, `git-cleanup.nu` goes too, and so do
   the three lines in `init.lua` that make nu the shell, which break `:%!sort`, `:grep` and `:make`.
2. **Keep zsh.** Its five lines become a file, which `setup.sh` adds to `~/.zshrc` on Linux.
3. **Keep tmux.** `setup.sh` has `~/.tmux.conf` read cfg's.
4. **Keep Ghostty.** Its three lines become a file, which Ghostty's own config includes.

## Pick

2: `setup.sh` already has a case for zsh on Linux, and the sessions on the server run in it. The only
other sign of use is tmux on the server, which holds the Left 4 Dead 2 server's console under a user of
its own, so it doesn't read your settings.
