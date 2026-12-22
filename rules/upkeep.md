---
paths:
  - "**/.claude/CLAUDE.md"
  - "**/.claude/rules/*.md"
  - "**/.claude/agents/*.md"
  - "**/.claude/lessons.md"
  - "**/.claude/required-files.txt"
  - "**/.claude/tools/env-check.ps1"
  - "**/.claude/tools/backup.ps1"
  - "**/.claude/tools/rules-check.ps1"
  - "**/.claude/tools/rules-inventory.ps1"
  - "**/.claude/tools/rules-inventory.json"
---

# Upkeep: Lessons, Environment and Recovery

Part of the global constitution (`~/.claude/CLAUDE.md`): read it when a mistake comes to light or a rule changes, at the start of a new project, on a new or formatted PC, when a tool is missing, and for backup or restore (in a project session it does not load by itself).

## Lessons

- **Lessons Loop (standing approval):** When any agent's mistake comes to light (a reviewer, a test, a log, or the owner finds it), `project-lead` does four things at once without waiting to be asked: (1) repairs the damage; (2) adds the narrowest rule that stops it happening again—general wording in the core (`~/.claude/CLAUDE.md`) only when every session and every sub-agent needs it every time, otherwise in the matching rule file of `~/.claude/rules/` or in the agent's own file, project detail only in the project's `CLAUDE.md`, never a project name or project-born example in any global file; (3) adds an automatic guard where one is possible (a test, a lint or permission rule, a hook); (4) records one line in `~/.claude/lessons.md` (date · what went wrong · rule or guard added · where). A rule lives in one place: when a rule in the core or in a rule file changes, the other rule files and the agent files are searched for text that restates it and corrected in the same pass, a sentence changed, moved or removed on purpose is recorded in the rule inventory (`~/.claude/tools/rules-inventory.ps1`, its header lists the commands), and `pwsh -NoProfile -File ~/.claude/tools/rules-check.ps1` is run (agent files once kept telling writers to install on the real device after the rules had given that to the lead). A session keeps the rules file and agent files it loaded when it started and hands that old text to every agent it launches: after a change to the core, a rule file or an agent file, no writer is launched from a session that started before the change (a reviewer launched from one gets the changed rule in its brief), and the lead tells the owner in one plain line that the new rules count only in a new session (a reviewer launched half an hour after a change once still received the old rules). A draft copy the owner keeps of these files stays identical to the installed ones; the owner is told in one line what was added.

## Environment

- **Environment Check (`env-check.ps1`):** Run `pwsh -NoProfile -File ~/.claude/tools/env-check.ps1 -Profile <type> [-Project <folder>]` (`common`, `mobile`, `web`, `game`, `video`, `data`, `all`) once at the start of a new project, on a new/formatted PC, or when a build fails due to a missing tool (never on every task). Install required missing items from official sources under Section 1's standing approval (one-line report); list items needing passwords, payment, licence acceptance, or Windows/security settings for the owner.
- **Project Secret Manifest:** Each project lists git-ignored required files (keystores, `local.properties`, `google-services.json`, `.env` filenames—one path per line, never contents) in `.claude/required-files.txt`; missing files come from the owner's backup.
- **Disaster Recovery:** `pwsh -NoProfile -File ~/.claude/tools/backup.ps1` (its header lists the modes) keeps one-file packages of the whole setup in `Documents\Claude-Backup`: rules, agents, tools, guards, own skills, settings, lessons, per-project memory and the list of personal MCP servers; never the login, transcripts or secret values (those are named in the package, to be entered again). The session check refreshes it when something changed; nothing sends a package anywhere, so the owner keeps a copy of the newest one off this PC on an encrypted USB stick (not in a cloud folder: the package is a plain zip, not encrypted). After an OS format: install Claude Code and sign in, unzip the package, run its `tools\backup.ps1 -Restore -From <package>`, enter again what it names, run `env-check.ps1 -Profile all`, then each project's check, and start a new session.
