[← Backlog](../BACKLOG.md)

# `git bd` in cfg, in half the lines

`branchdiff` in cfg's `git/config` is 32 lines of escaped shell. It goes through the branches twice,
by way of two named pipes, and starts several processes for each branch. Git has counted ahead and
behind by itself since 2.41 (`%(ahead-behind:…)` in `for-each-ref`), and since 2.48 a fetch sets
`origin/HEAD`, so there's no need to ask the remote for its default branch.

This does the same in one pass. In a scratch repo of 305 branches, on Linux, it printed the same,
byte for byte, without a base and with five different ones, in 0.02 s, not 1.36:

```gitconfig
	# Each branch, and how far it's ahead of the base and behind it.
	branchdiff = "!f() { \
		base=${1:-$(git rev-parse --abbrev-ref origin/HEAD)} && \
		git for-each-ref --format=\"%(HEAD) %(refname:short) %(ahead-behind:$base)\" refs/heads | \
		awk -v base=\"$base\" ' \
			function bar(n, c,  s, i) { for (i = 0; i < n && i < 20; i++) s = s c; return n > 20 ? s \"»\" : s } \
			{ if ($1 != \"*\") $0 = \"- \" $0 } \
			$2 != base { n++; cur[n] = $1; name[n] = $2; a[n] = $3; b[n] = $4 } \
			length($2) > w { w = length($2) } \
			END { for (i = 1; i <= n; i++) { \
				s = sprintf(\"%-\" w \"s\", name[i]); \
				printf \"%s \\033[32m%s\\033[0m\\033[31m%s\\033[0m  (ahead %d, behind %d)\\n\", \
					cur[i] == \"*\" ? \"* \\033[1;36m\" s \"\\033[0m\" : \"  \" s, bar(a[i], \"+\"), bar(b[i], \"-\"), a[i], b[i] } }'; \
	}; f"
```

It was tried with mawk, and with gawk, which Git for Windows brings. Two small things differ when the
base doesn't exist: the message is Git's own (`failed to find 'nope'`), and the exit code awk's, 0.
