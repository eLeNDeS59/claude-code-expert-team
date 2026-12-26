# Safety settings and backup

English | [Türkçe](safety-and-backup.tr.md)

[Back to the front page](../README.md)

- [Safety settings](#safety-settings): the optional permission rules for Claude Code
- [Backup: what happens by itself](#backup-what-happens-by-itself): read it before you switch the session check on

## Safety settings

[`settings.example.json`](../settings.example.json) holds two blocks for Claude Code: `permissions` (optional) and
`hooks` (the guards of [install step 2](install.md#2-switch-the-guards-on-windows)). It does not contain plugins,
marketplaces or any personal key.

Claude Code evaluates permission rules in the order **deny, then ask, then allow**: the first matching rule wins, so a
`deny` always beats an `ask` or an `allow`.

- **`ask`** (98 rules, the same set for `Bash` and `PowerShell`): Claude asks for your confirmation every time. Used for
  `git commit`, `git push`, branch creation, merge, rebase, tags, pull requests, releases and other `gh` commands that
  publish, and for recursive deletes.
- **`deny`** (103 rules): Claude's built-in tools are stopped from doing it. Used for reading secret files (`.env*`,
  keystores, certificates, key files, service-account JSON, `~/.ssh`, git, npm, `.netrc` and AWS credentials, GitHub
  CLI credentials), editing `.env*`, git commands that destroy history or work (`reset --hard`, `clean`, `restore`,
  `checkout --`, `stash drop`/`clear`, `reflog expire`, `gc --prune`, `filter-branch`, `update-ref -d`), force pushes
  and `gh auth token`.

These rules stop Claude's built-in tools and the usual shell forms; they are not a hard security boundary (a script can
still reach a file). For a hard boundary use Claude Code's sandbox, see the
[permissions](https://code.claude.com/docs/en/permissions) and [sandboxing](https://code.claude.com/docs/en/sandboxing)
documentation.

To use them, do not overwrite your own file: open `~/.claude/settings.json` and merge the `ask` and `deny` lists into
the `"permissions"` block you already have (create the block if there is none). Remove a line if it gets in your way.
The `hooks` block in the example uses a made-up path: always take the block that `rules-check.ps1 -ExpectedHooks`
prints for your own folder, because a guard registered under another path does not count.

## Backup: what happens by itself

Once the session check is switched on, every session start runs `tools/backup.ps1 -MakeIfDue` in the background. When
something that belongs in the package has changed, it writes a new package to `Documents\Claude-Backup`
(`claude-backup-<time>.zip`). Know this before you switch it on:

- **In the package:** `CLAUDE.md`, the rule files, agents, tools, guards, your own skills and commands,
  `settings.json` and `settings.local.json` with secret values replaced by a marker, `lessons.md`, per-project memory,
  the list of your personal MCP servers, the list of your project folders, hand-off notes, output styles, key bindings
  and the plugin lists. **Never:** the login, conversation transcripts, plugin downloads, or files that look like a
  secret store.
- **The package is a plain zip, not encrypted**, and it holds your rules and project notes. Nothing sends it anywhere.
  If your Documents folder is synced to a cloud service (OneDrive, for example), the packages are synced with it; keep
  them out of the cloud, or do not switch the session check on.
- Secrets are removed as far as a tool can tell. The header of `tools/backup.ps1` lists, under "What it cannot
  promise", the shapes of secret it does not recognise. A file that only looks as if it holds a secret is **already
  in the package** when you are told: take the secret out, or answer `leave out: <path>` in
  `~/.claude/backup-reviewed.txt`, and delete the older packages that still hold it.
- Older packages are removed by themselves (kept: the newest three, one for each day of the last week and one for each
  week of the last four weeks), so something you deleted can still be in one for about four weeks. If your notes hold other
  people's or an employer's data, protecting this unencrypted copy is your responsibility. To remove everything,
  unregister the session check and delete `Documents\Claude-Backup`.
- A package on the same disk does not survive a format: keep a copy of the newest one off the PC, on an encrypted USB
  stick. `backup.ps1 -Restore -From <package>` puts one back; `RESTORE.txt` inside the package lists the steps.
- To leave the backup out, do not register `session-check.ps1` (the rules check then reports that it is not
  registered; that is the price of leaving it out).
