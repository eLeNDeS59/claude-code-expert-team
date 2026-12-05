# Claude Code Expert Team

[![License: CC BY-ND 4.0](https://img.shields.io/badge/License-CC%20BY--ND%204.0-lightgrey.svg)](LICENSE)

English | [Türkçe](README.tr.md)

**Turn plain-language requests into expert-quality work: a constitution and 26-agent team for Claude Code.**

This repository holds one global `CLAUDE.md` (the rules Claude follows in every project), 26 sub-agent definitions
(`agents/`) and one environment-check script (`tools/env-check.ps1`).

## Why

You should not need to know a field's vocabulary to get an expert's result. You say "make this screen nicer" or "I
need the privacy text"; the lead agent turns that into the brief a top specialist would write (standards by name,
acceptance criteria, edge cases, what not to do), picks writers and reviewers, and checks the real output before you
ever see it. The rules were written by one developer for their own daily work and are shared as they are.

## Highlights

- **Expert brief:** your everyday words become a specialist's brief before any agent starts (`CLAUDE.md` section 3, step 1).
- **Working Discipline:** one shared block in `CLAUDE.md` section 4 that every agent follows (agents load `CLAUDE.md` themselves, so the agent files stay short): better the brief, fix what you find on the way, time limits and honest status, stay in scope, consistency, know your limits, sources first, app memory decided by Claude, no bad work or wasted quota, agent memory, build memory sized to the project.
- **Certainty gate:** an agent reports "done" only with evidence per claim (the command it ran and its result). Eight known weak spots are checked before every report: device tests (a test that never ran is "not run"), warnings (proven by a real non-quiet build plus lint), user data (damaged file, newer format, double restore, crash mid-write), real use on the real device, the owner's words (built as meant, naming the reading chosen), generated content (separate native-level review), crashes (crash records read after every install and a scripted stress pass; any crash blocks "done") and shared machines (atomic locks, installs only to the locked device).
- **Red-team security agent:** `security-auditor` attacks your own app and services (never third-party systems, production data or your phone), proves each weakness with a reproducible attack, fixes the root cause, keeps the attack as a regression test, and its fixes get an independent `code-reviewer` pass. It runs on its own model tier (`fable`), which costs more per token than the default model.
- **Post-quantum encryption by default:** key exchanges that protect user data use hybrid ML-KEM (X25519 + ML-KEM-768); the data itself AES-256-GCM or ChaCha20-Poly1305; on-device data under a platform-keystore key.
- **Deletions decided by the lead:** no agent deletes anything on its own; `project-lead` decides and tells you in one plain line what goes away. Your own stored data is never deleted without your explicit yes. Other delivery rules: build what was approved, no regressions before an install, a red test never rolls the app back, delivery paths (reminders, alarms) checked where they are set, user data survives every exit, real use on the real device.
- **Plain words, no code:** questions and reports to you describe what you would see or lose, never code or file names (delete this rule if you read code).
- **Skills and plugins compatibility map:** installed skills and plugins are methods, `CLAUDE.md` is the law: generic agents are replaced by roster agents, git steps stop at your gate, deletion steps only list candidates.
- **Five-layer pre-delivery verification:** everything that models something real passes five checks before you see it: real-life rules first, measurable rules turned into automatic checks, a self-review of the real result like a demanding critic, a walkthrough as the person who will use it (do the task from start to finish, recover from a mistake, use the screen one-handed), and going beyond one expert (several experts' eyes, every case instead of a sample, every number computed twice, a deliberate attempt to break it).
- **Rulebook:** each real-world rule (a law article, a rate, a formula, a safety dimension) is written into a per-section rulebook (`docs/rules/<section>.md`) with its official source, the code location and the test that proves it; yearly values are re-checked every 1 January and never guessed.
- **Lessons Loop:** when an agent's mistake comes to light, the lead repairs it, adds the narrowest rule that stops it happening again, adds an automatic guard where possible (test, lint or permission rule, hook) and records one line in `~/.claude/lessons.md` (`lessons.md` in this repository is the empty template).
- **Independent review before anything public:** repositories, releases, store listings, websites and e-mail drafts get one pass by an agent that did not write them, asked whether anything is personal, private or taken from another project.
- **Picture before tests:** every visible change is rendered once and shown to you first; long tests start only after your OK.
- **Red and yellow at once:** a task is done only with zero lint errors, zero warnings and every touched test green; nothing is left "for later".
- **Approval gates:** no `git commit`, `git push`, branch or PR, no e-mail, no store upload or payment-related step without your explicit yes; working code is never deleted by an agent on its own.
- **Licence-safe open-source research:** every new feature starts with a GitHub search; code is reused only under MIT, Apache-2.0, BSD or ISC with attribution; GPL, AGPL, NC and unclear projects are read for ideas only.
- **Legal compliance module:** an example module (Türkiye + EU) that `legal-ip-advisor` checks features against; the agents decide from official sources and pick the most conservative option instead of sending you to a lawyer. Swap in your own country's module.
- **Shared-device and build locks, build memory:** when several agents could use one phone, emulator or project build, a lock file makes them take turns, so parallel agents never crash each other's builds; when a compiler runs out of memory the agents raise its heap in the project's build settings (sized to the machine) instead of retrying.
- **Interrupted-agent resume:** after a network or API error an agent is resumed, not restarted, so finished edits are kept.
- **Effort selection:** high effort for normal work, extra high for hard parts (repeated failures, security, architecture); models are set per agent.
- **Settings watch and safety settings example:** at session start Claude checks your Claude Code settings and tells you in one line what is off; `settings.example.json` is an optional permission set (commits, pushes and releases ask first; secret files and history-destroying git commands are denied).

## How it works

```mermaid
flowchart TD
    A[Your request in plain words] --> B[Expert brief by project-lead]
    B --> C[Research: law, licences, open-source projects, competitors]
    C --> D[Plan + wireframe]
    D --> E{Your approval}
    E -->|yes| F[Writer and reviewer pairs]
    E -->|changes| D
    F --> G[Real-life checks and critic self-review]
    G --> H[Picture first, your OK]
    H --> I[Tests: only what the change touches, then the full suite]
    I --> J[Install on the test device]
    J --> K[git status / diff summary]
    K --> L{Your approval}
    L -->|yes| M[Commit]
```

Sub-agents load your `~/.claude/CLAUDE.md` on their own (see the Claude Code
[sub-agents documentation](https://code.claude.com/docs/en/sub-agents)). That is why the agent files are short: shared
rules such as the Working Discipline live once in `CLAUDE.md`, and each agent file only holds that role's own rules.

More detail: [docs/how-it-works.md](docs/how-it-works.md).

## The 26 agents

Agent files live in `~/.claude/agents/` after you install them. Model, effort and tools below are read from each file's
frontmatter. Access legend: **RW** = has the Edit/Write tools, **RO** = no Edit/Write tools; **Bash** = shell,
**Web** = WebFetch (plus WebSearch where listed), **Docs** = the context7 documentation tools.

| Agent | Role | Kind | Model | Effort | Access |
|---|---|---|---|---|---|
| `project-lead` | Orchestrates the team, writes the expert brief, enforces approval gates | Lead | inherit | - | RW, Bash, Agent, Web (+WebSearch), Docs |
| `android-developer` | Native Android and Kotlin Multiplatform (Kotlin, Jetpack Compose) app code, with tests | Core writer | inherit | - | RW, Bash, Web, Docs |
| `ios-developer` | iOS (Swift, SwiftUI, KMP shared code), parity with Android | Core writer | inherit | - | RW, Bash, Web, Docs |
| `web-developer` | Web front ends and PHP/JS sites, security first | Core writer | inherit | - | RW, Bash, Web, Docs |
| `backend-developer` | Servers, APIs, cloud functions, databases | Core writer | inherit | - | RW, Bash, Web, Docs |
| `ai-ml-engineer` | On-device AI: speech, voice grammars, ML models, prompts and evaluation sets | Core writer | inherit | - | RW, Bash, Web (+WebSearch), Docs |
| `test-engineer` | Automated tests and fixtures; bugs reproduced as failing tests first | Core writer | sonnet | - | RW, Bash, Web, Docs |
| `data-asset-engineer` | Data pipelines, build scripts, licensed assets with size budgets | Core writer | sonnet | - | RW, Bash, Web, Docs |
| `localization-ux-writer` | App copy, translations, voice phrases, store texts | Core writer | sonnet | - | RW, Bash, Web |
| `docs-writer` | README, CHANGELOG, handoff notes, listing and policy drafts | Core writer | sonnet | - | RW, Web |
| `devops-engineer` | Build, CI/CD, signing, store packaging, size budgets | Core writer | inherit | - | RW, Bash, Web, Docs |
| `code-reviewer` | Dead code, zero-warning builds, root-cause fixes, change control | Core reviewer | inherit | - | RO, Bash, Web, Docs |
| `security-auditor` | Red team: attacks your own app and services, then fixes and re-tests; web/PHP and mobile security, privacy-law compliance, secrets | Core writer | fable | - | RW, Bash, Web (+WebSearch), Docs |
| `qa-accessibility-lead` | Automated tests, ISO/IEC 25010, WCAG, offline and error resilience | Core reviewer | sonnet | medium | RO, Bash, Web, Docs |
| `ui-ux-architect` | Wireframes (ASCII, Mermaid, SVG) before code; interface design | Core reviewer | inherit | - | RO, Web, Docs |
| `legal-ip-advisor` | Copyright, trademark, licence and privacy-law risks | Core reviewer | inherit | - | RO, Web (+WebSearch), Docs |
| `performance-optimizer` | Bundle size, Lighthouse, memory and frame rate | Core reviewer | sonnet | medium | RO, Bash, Web, Docs |
| `mobile-store-specialist` | Android/iOS parity, store compliance, age ratings | Core reviewer | sonnet | medium | RO, Bash, Web (+WebSearch), Docs |
| `competitor-analyst` | Benchmarks competing apps, games and sites | Core reviewer | sonnet | medium | RO, Web (+WebSearch) |
| `growth-aso-seo` | Store listing optimisation, technical SEO, launch readiness | Core reviewer | sonnet | medium | RO, Web (+WebSearch) |
| `release-git-manager` | Dependency versions, `git status`/diff audits, git approval gate | Core reviewer | haiku | low | RO, Bash, Web, Docs |
| `content-writer` | Blog, social, e-mail and YouTube script copy | Bench writer | sonnet | - | RW, Web (+WebSearch) |
| `video-producer` | Video/audio pipelines, subtitles, YouTube API automation | Bench writer | sonnet | - | RW, Bash, Web (+WebSearch), Docs |
| `game-developer` | Original games (Godot, Unity, web), with tests | Bench writer | inherit | - | RW, Bash, Web (+WebSearch), Docs |
| `visual-designer` | Original SVG icons, logos, design tokens, thumbnails | Bench writer | inherit | - | RW, Bash, Web |
| `data-analyst` | SQL, spreadsheets, dashboards, privacy-safe analytics | Bench writer | sonnet | - | RW, Bash, Web, Docs |

The roster is 1 lead, 11 core writers, 9 core reviewers and 5 bench writers. Every writer has at least one reviewer
(`security-auditor` writes its own fixes, and an independent `code-reviewer` checks them); the pairing by project type
is the table in `CLAUDE.md` section 4. The bench writers are called only when a project needs them. At most 21 agents
run at once.

## Who is "the owner"?

**The owner is you**: the person the agents work for. Every rule that says "the owner" describes you. The `CLAUDE.md`
in this repository starts with an **Owner profile** that you fill in once:

| Owner profile field | What to write | Example (made-up person) |
|---|---|---|
| Owner name (`{{OWNER_NAME}}`) | Your name | Ayşe Yılmaz |
| Communication language (`{{LANGUAGE}}`) | The language you want replies, summaries and reports in | Turkish |
| Country and time zone (`{{COUNTRY}}`, `{{TIMEZONE}}`) | Where you are; used for localisation, store and payment setups | Türkiye, UTC+3 |
| Legal modules (`{{LEGAL_MODULES}}`) | The laws that apply to your projects | Türkiye + EU, or your own country |
| Test devices (`{{TEST_DEVICES}}`) | Phones and emulators, which one is your daily device; leave empty if none | Pixel 8 (adb serial number) |
| Image and video tool (`{{IMAGE_TOOL}}`) | The tool you use to make pictures Claude asks for; leave empty if none | any image generator you use |

Filling in these fields for your own use is not against the licence (CC BY-ND 4.0).

## Quick start

Needs [Claude Code](https://docs.claude.com/en/docs/claude-code). The files go to `~/.claude/` (`CLAUDE.md`,
`agents/`, `tools/`). **This overwrites files with the same names in `~/.claude`: back them up first** (the commands
below do it).

### Option 1: one download (everything in one zip)

Download **[claude-code-expert-team.zip](https://github.com/eLeNDeS59/claude-code-expert-team/releases/latest/download/claude-code-expert-team.zip)**
(latest release). It holds a ready `.claude` folder: `CLAUDE.md`, all 26 agents and the tools (`settings.example.json`
sits next to it in the repository and is optional, see "Safety settings" below). Back up your own
`~/.claude/CLAUDE.md`, `agents/` and `tools/` first, then extract the zip into your home folder (`~` on macOS/Linux,
`C:\Users\<you>` on Windows) so its `.claude` folder merges with yours. `INSTALL.txt` inside the zip says the same in
English and Turkish.

### Option 2: from the repository

macOS / Linux:

```bash
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
bk=~/.claude-backup-$(date +%Y%m%d-%H%M%S); mkdir -p "$bk"
for p in CLAUDE.md agents tools; do [ -e ~/.claude/$p ] && cp -R ~/.claude/$p "$bk"/; done
mkdir -p ~/.claude/agents ~/.claude/tools
cp agents/*.md ~/.claude/agents/
cp tools/env-check.ps1 ~/.claude/tools/
cp CLAUDE.md ~/.claude/CLAUDE.md
```

Windows (PowerShell):

```powershell
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
$bk = "$HOME\.claude-backup-$(Get-Date -Format yyyyMMdd-HHmmss)"; New-Item -ItemType Directory $bk | Out-Null
foreach ($p in 'CLAUDE.md','agents','tools') { if (Test-Path "$HOME\.claude\$p") { Copy-Item "$HOME\.claude\$p" $bk -Recurse } }
New-Item -ItemType Directory -Force "$HOME\.claude\agents","$HOME\.claude\tools" | Out-Null
Copy-Item .\agents\*.md "$HOME\.claude\agents\" -Force
Copy-Item .\tools\env-check.ps1 "$HOME\.claude\tools\" -Force
Copy-Item .\CLAUDE.md "$HOME\.claude\CLAUDE.md" -Force
```

Then open `~/.claude/CLAUDE.md`, fill in the **Owner profile** and delete the "START HERE" comment. Optionally run
the environment check (it only reads and prints; it installs nothing, and uses `winget`-based advice, so it is aimed at
Windows with PowerShell 7):

```powershell
pwsh -NoProfile -File ~/.claude/tools/env-check.ps1 -Profile common
```

Optionally also add the safety settings from `settings.example.json` to your own `~/.claude/settings.json` (it is not
copied automatically, because it must be merged with your existing settings; see the next section).

## Safety settings (optional)

`settings.example.json` holds only a `permissions` block for Claude Code. It does not contain plugins, marketplaces or
any personal key. Claude Code evaluates permission rules in the order **deny, then ask, then allow**: the first
matching rule wins, so a `deny` always beats an `ask` or an `allow`.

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

To use it, do not overwrite your own file: open `~/.claude/settings.json` and merge the `ask` and `deny` lists into the
`"permissions"` block you already have (create the block if there is none). Rules are written for both the `Bash` and
the `PowerShell` tool. Remove a line if it gets in your way. Source: the Claude Code permissions documentation,
<https://code.claude.com/docs/en/permissions>. These rules are a safety net, not a substitute for the approval gates in
`CLAUDE.md`.

## Customize

You can adapt the copy you download for your own use, starting with the Owner profile placeholders; see
[docs/customize.md](docs/customize.md). The project is published as-is: no issues, discussions or pull requests, see
[CONTRIBUTING.md](CONTRIBUTING.md).

## FAQ

**Why so many approval gates?** Agents work fast and can change a lot in minutes. Commits, pushes, deletions, e-mails
and uploads are hard or impossible to undo, so each one waits for your explicit yes. Anything reversible and routine
(reading, tests, local edits) does not wait.

**How are the model and effort chosen?** Per agent, in its frontmatter (`model:` and, for some, `effort:`): code that
ships, law, signing and the designers (`ui-ux-architect`, `visual-designer`) use the session's model (`inherit`),
`security-auditor` (the red team) uses `fable`, tests, assets, copy, docs, QA, performance, store and market work use
`sonnet`, the git summary uses `haiku`. If your Claude Code has no model called `fable`, change that one line to
`inherit`. In addition `CLAUDE.md` tells Claude to choose high effort for normal work and extra high for hard parts,
without asking you.

**Can I change it?** You can adapt the copy you download for your own use as you like (the Owner profile included). You
cannot publish a modified version (CC BY-ND 4.0). The original repository on GitHub is updated only by the maintainer.

**Is it enforced?** `CLAUDE.md` itself is not: its rules are instructions that Claude reads, and results depend on the
model and on you reading the reports. The optional permission settings do stop Claude's tools from running the listed
commands, but they are not absolute (see "Safety settings"). Neither replaces your own review.

**What does it allow Claude to do on its own?** The standing approval in section 1 lets Claude install tools and
add MCP servers or skills from official sources without asking, never anything needing your passwords, tokens or payment,
and it must tell you in one line. Read `CLAUDE.md` before you install it.

**Does it only work on Windows?** The rules and agents are plain Markdown and do not depend on the OS. Only
`env-check.ps1` is Windows/PowerShell-oriented.

## Licence

Licensed under [Creative Commons Attribution-NoDerivatives 4.0 International (CC BY-ND 4.0)](LICENSE). You may
share it, also commercially, with credit; you may not publish modified versions.

Not legal advice: the legal module is an example, and you remain responsible for your own compliance.
