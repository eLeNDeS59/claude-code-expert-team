# FAQ

English | [Türkçe](faq.tr.md)

[Back to the front page](../README.md)

## Why so many approval gates?

Agents work fast and can change a lot in minutes. Commits, pushes, deletions, e-mails and uploads are hard or
impossible to undo, so each one waits for your explicit yes, with one exception: which code and files are removed is the
lead's decision (it tells you in one line, and everything stays recoverable from git). Your own stored data is never
deleted without your yes. Anything reversible and routine (reading, tests, local edits) does not wait.

## How are the model and effort chosen?

Per agent, in its frontmatter (`model:` and `effort:`), and the same defaults are written in the tiering rule of
[`rules/lead-team.md`](../rules/lead-team.md): `fable` for `security-auditor` (a miss there means a breach), `opus` for
code that ships, its review, release engineering and design, `sonnet` for well-scoped work from a precise brief.
`legal-ip-advisor` and `test-engineer` run on `sonnet` at the highest effort the rules use (`xhigh`). The lead lowers a
tier for mechanical work a tool proves and raises it for what is costly when wrong, legal decisions included.

If your Claude Code has no model called `fable`, ask Claude to change that agent to `opus` in its frontmatter and in the
tiering rule, and to record the change in the rule inventory (the rules check compares the two places).

## Can I change it?

You can adapt the copy you download for your own use as you like (the Owner Profile included). You cannot publish a
modified version (CC BY-ND 4.0). The original repository on GitHub is updated only by the maintainer. How to change a
rule without breaking the check: [customize.md](customize.md).

## Is it enforced?

The rules themselves are instructions that Claude reads; results depend on the model and on you reading the reports. The
guards and the optional permission settings do stop the calls they recognise, but each has blind spots (see
[The four guards](guards.md) and [Safety settings](safety-and-backup.md#safety-settings)). Neither replaces your own
review.

## What does it allow Claude to do on its own?

The standing approval in section 1 lets Claude install tools and add MCP servers or skills from official sources without
asking, never anything needing your passwords, tokens or payment, and it must tell you in one line. The lead also
decides which code and files are removed (it tells you in one line, and everything stays recoverable from git), and
after an agent's mistake it may add a rule, change an agent file or add a guard in your `~/.claude` and tell you
afterwards ([`rules/upkeep.md`](../rules/upkeep.md), Lessons Loop). Read [`CLAUDE.md`](../CLAUDE.md) before you install
it.

## Does it only work on Windows?

The rules, the agents and the skill are plain Markdown and do not depend on the OS. The guards and the tools are PowerShell 7 scripts
written for and tested on Windows only. Without them the written rules still apply, but nothing checks them
automatically, and the rules name tools (`lock.ps1`, `rules-check.ps1`) you would not have.

## Does it cost anything?

The files are free to download and use. The work itself runs on your own Claude plan: several agents and their review
rounds use more of its allowance than one quick answer does. That is why small tasks go to the lead with one reviewer,
and only bigger work gets a whole team.

## The rules check fails after I edited a rule. Why?

Every sentence is in the rule inventory. Put the text back, or record the change (`rules-inventory.ps1 -Reword`,
`-Retire`, `-Move` or `-Add`, each with a reason) and replace the pin line in `rules-check.ps1` with the one `-Pin`
prints. Asking Claude to "record my rule change in the inventory and pin it" does the same.
