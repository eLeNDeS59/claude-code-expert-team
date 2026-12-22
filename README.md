# Claude Code Expert Team

[![License: CC BY-ND 4.0](https://img.shields.io/badge/License-CC%20BY--ND%204.0-lightgrey.svg)](LICENSE)

English | [Türkçe](README.tr.md)

**Turn plain-language requests into expert-quality work: a constitution, a 26-agent team and four automatic guards for Claude Code.**

Independent, unofficial project: not affiliated with, endorsed by or sponsored by Anthropic. Claude, Claude Code and
Anthropic are trademarks of Anthropic, PBC; other names belong to their owners and are used only to say what this
project works with.

This repository holds one global `CLAUDE.md` (the core rules Claude follows in every project), ten rule files that
load only where they apply (`rules/`), 26 sub-agent definitions (`agents/`), four guard scripts with their tests
(`hooks/`) and the tools the rules name (`tools/`: a shared lock, a rules check with a rule inventory, a backup, an
environment check and two helpers).

## Why

You should not need to know a field's vocabulary to get an expert's result. You say "make this screen nicer" or "I
need the privacy text"; the lead agent turns that into the brief a top specialist would write (standards by name,
acceptance criteria, edge cases, what not to do), picks writers and reviewers, and checks the real output before you
ever see it. The rules were written by one developer for their own daily work and are shared as they are.

## Highlights

- **Expert brief:** your everyday words become a specialist's brief before any agent starts (`CLAUDE.md` section 3, step 1).
- **A short core and ten rule files:** `CLAUDE.md` holds only what every session and every sub-agent needs every time (it has a size limit that is checked). Everything else lives in `rules/` and loads by itself only when a matching file is opened: Android and iOS, web and PHP, builds and locks, copies and claims, features and screens, legal and licences, encryption, the lead's team rules, skills and plugins, upkeep. A table at the top of the core says which file to read before which work.
- **Rule inventory:** every sentence, table row and heading of the core and the rule files has a numbered entry. A sentence that is lost, doubled, moved or changed without a record makes the rules check fail at the next session start, so the rules cannot erode unseen.
- **Four automatic guards** (hooks: three run before a tool call, one at session start): a device and build guard, a roster guard, a delete guard and a session check. They stop what an agent may forget; see [The four guards](#the-four-guards) for what each one stops and what it does **not** see.
- **Working Discipline:** one shared block in `CLAUDE.md` section 4 that every agent follows (agents load `CLAUDE.md` themselves, so the agent files stay short): better the brief, fix what you find on the way, time limits and honest status, stay in scope, consistency, know your limits, sources first, no bad work or wasted quota.
- **Certainty gate:** an agent reports "done" only with evidence per claim (the command it ran and its result). Known weak spots are checked before every report: warnings (proven by a real non-quiet build plus lint), user data (damaged file, newer format, double restore, crash mid-write), real use on the real device, the owner's words (built as meant, naming the reading chosen), generated content (separate native-level review), and on a phone or emulator device tests (a test that never ran is "not run"), crashes, a real renderer and shared machines.
- **One lock tool:** builds, tests and device work run under one shared, tested lock tool (`tools/lock.ps1`), so parallel agents and sessions take turns on a phone, an emulator or a project build instead of crashing each other. A session claims a task before it changes files, and a writer works in its own copy that comes home in one checked step (`tools/copy-home.ps1`).
- **Fast lane for small visible changes:** a change to what is shown only (a text, a colour, an icon, spacing) is made in minutes and shown to you as a picture; the heavy steps (independent review, full test suite, whole-app tour, install, commit) then run once for all waiting changes together.
- **Red-team security agent:** `security-auditor` attacks your own app and services (never third-party systems, production data or your phone), proves each weakness with a reproducible attack, fixes the root cause, keeps the attack as a regression test, and its fixes get an independent `code-reviewer` pass.
- **Post-quantum encryption by default** (`rules/encryption.md`): key exchanges that protect user data use hybrid ML-KEM (X25519 + ML-KEM-768); the data itself AES-256-GCM or ChaCha20-Poly1305; on-device data under a platform-keystore key.
- **Deletions decided by the lead:** no agent deletes anything on its own; `project-lead` decides and tells you in one plain line what goes away. Your own stored data is never deleted without your explicit yes.
- **Plain words, no code:** questions and reports to you describe what you would see or lose, never code or file names (change this rule if you read code).
- **Skills and plugins compatibility map** (`rules/skills-plugins.md`): installed skills and plugins are methods, `CLAUDE.md` is the law: generic agents are replaced by roster agents, git steps stop at your gate, deletion steps only list candidates.
- **Five-layer pre-delivery verification** (`rules/features-and-screens.md`): everything that models something real passes five checks before you see it: real-life rules first, measurable rules turned into automatic checks, a self-review of the real result like a demanding critic, a walkthrough as the person who will use it, and going beyond one expert (several experts' eyes, every case instead of a sample, every number computed twice, a deliberate attempt to break it).
- **Rulebook:** each real-world rule (a law article, a rate, a formula, a safety dimension) is written into a per-section rulebook (`docs/rules/<section>.md` in the project) with its official source, the code location and the test that proves it.
- **Lessons Loop** (`rules/upkeep.md`): when an agent's mistake comes to light, the lead repairs it, adds the narrowest rule that stops it happening again, adds an automatic guard where possible and records one line in `~/.claude/lessons.md` (`lessons.md` in this repository is the empty template).
- **Independent review before anything public and before every install:** repositories, releases, store listings, websites and e-mail drafts get one pass by an agent that did not write them; so does every task in a build before it is installed on your device.
- **Picture before tests:** every visible change is rendered once and shown to you first; long tests start only after your OK.
- **Red and yellow at once:** a task is done only with zero errors, zero warnings and every touched test green; warnings are fixed, never silenced.
- **Approval gates:** no `git commit`, `git push`, branch or PR, no e-mail, no store upload without your explicit yes. A standing approval for local commits counts only when you gave it yourself and it is written into the project's own `CLAUDE.md`; pushes and publishing always need a fresh yes.
- **Licence-safe open-source research:** every new feature starts with a GitHub search; code is reused only under MIT, Apache-2.0, BSD or ISC with attribution.
- **Legal compliance module** (`rules/legal-licences.md`): an example module (Türkiye + EU) that `legal-ip-advisor` checks features against; the agents decide from official sources and pick the most conservative option. Swap in your own country's module.
- **Backup of the setup:** `tools/backup.ps1` keeps one-file packages of your Claude setup (rules, agents, tools, guards, settings without secret values, lessons, per-project memory) and can put one back after a format. Read [Backup](#backup-what-happens-by-itself) before you switch the session check on.
- **Settings watch and safety settings example:** at session start Claude checks your Claude Code settings and tells you in one line what is off; `settings.example.json` holds an optional permission set and the hooks block that switches the guards on.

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
    I --> R[Independent review]
    R --> J[Install on the test device]
    J --> K[git status / diff summary]
    K --> L{Your approval}
    L -->|yes| M[Commit]
```

Sub-agents load your `~/.claude/CLAUDE.md` on their own (see the Claude Code
[sub-agents documentation](https://code.claude.com/docs/en/sub-agents)). That is why the agent files are short: shared
rules such as the Working Discipline live once in `CLAUDE.md`, and each agent file only holds that role's own rules.
A rule file in `~/.claude/rules/` starts with a `paths:` list and loads by itself when a session opens a file that
matches it; the core's table tells an agent which rule file to read first when none was loaded.

More detail: [docs/how-it-works.md](docs/how-it-works.md).

## The 26 agents

Agent files live in `~/.claude/agents/` after you install them. Model, effort and tools below are read from each file's
frontmatter. Access legend: **RW** = has the Edit/Write tools, **RO** = no Edit/Write tools; **Bash** = shell,
**Web** = WebFetch (plus WebSearch where listed), **Docs** = the context7 documentation tools.

| Agent | Role | Kind | Model | Effort | Access |
|---|---|---|---|---|---|
| `project-lead` | Orchestrates the team, writes the expert brief, enforces approval gates | Lead | inherit | - | RW, Bash, Agent, Web (+WebSearch), Docs |
| `android-developer` | Native Android and Kotlin Multiplatform (Kotlin, Jetpack Compose) app code, with tests | Core writer | opus | high | RW, Bash, Web, Docs |
| `ios-developer` | iOS (Swift, SwiftUI, KMP shared code), parity with Android | Core writer | opus | high | RW, Bash, Web, Docs |
| `web-developer` | Web front ends and PHP/JS sites, security first | Core writer | opus | high | RW, Bash, Web, Docs |
| `backend-developer` | Servers, APIs, cloud functions, databases | Core writer | opus | high | RW, Bash, Web, Docs |
| `ai-ml-engineer` | On-device AI: speech, voice grammars, ML models, prompts and evaluation sets | Core writer | opus | high | RW, Bash, Web (+WebSearch), Docs |
| `test-engineer` | Automated tests and fixtures; bugs reproduced as failing tests first | Core writer | sonnet | high | RW, Bash, Web, Docs |
| `data-asset-engineer` | Data pipelines, build scripts, licensed assets with size budgets | Core writer | sonnet | medium | RW, Bash, Web, Docs |
| `localization-ux-writer` | App copy, translations, voice phrases, store texts | Core writer | sonnet | medium | RW, Bash, Web |
| `docs-writer` | README, CHANGELOG, handoff notes, listing and policy drafts | Core writer | sonnet | medium | RW, Web |
| `devops-engineer` | Build, CI/CD, signing, store packaging, size budgets | Core writer | opus | high | RW, Bash, Web, Docs |
| `security-auditor` | Red team: attacks your own app and services, then fixes and re-tests; web/PHP and mobile security, privacy-law compliance, secrets | Core writer | fable | high | RW, Bash, Web (+WebSearch), Docs |
| `code-reviewer` | Independent review before install or commit: bugs and data-loss paths first, then tests, change control, warnings, root-cause quality | Core reviewer | opus | high | RO, Bash, Web, Docs |
| `qa-accessibility-lead` | Automated tests, ISO/IEC 25010, WCAG, offline and error resilience | Core reviewer | sonnet | high | RO, Bash, Web, Docs |
| `ui-ux-architect` | Wireframes (ASCII, Mermaid, SVG) before code; interface design | Core reviewer | opus | high | RO, Web, Docs |
| `legal-ip-advisor` | Copyright, trademark, licence and privacy-law risks | Core reviewer | fable | high | RO, Web (+WebSearch), Docs |
| `performance-optimizer` | Bundle size, Lighthouse, memory and frame rate | Core reviewer | sonnet | medium | RO, Bash, Web, Docs |
| `mobile-store-specialist` | Android/iOS parity, store compliance, age ratings | Core reviewer | sonnet | high | RO, Bash, Web (+WebSearch), Docs |
| `competitor-analyst` | Benchmarks competing apps, games and sites | Core reviewer | sonnet | medium | RO, Web (+WebSearch) |
| `growth-aso-seo` | Store listing optimisation, technical SEO, launch readiness | Core reviewer | sonnet | medium | RO, Web (+WebSearch) |
| `release-git-manager` | Dependency versions, `git status`/diff audits, git approval gate | Core reviewer | sonnet | medium | RO, Bash, Web, Docs |
| `content-writer` | Blog, social, e-mail and YouTube script copy | Bench writer | sonnet | medium | RW, Web (+WebSearch) |
| `video-producer` | Video/audio pipelines, subtitles, YouTube API automation | Bench writer | sonnet | medium | RW, Bash, Web (+WebSearch), Docs |
| `game-developer` | Original games (Godot, Unity, web), with tests | Bench writer | opus | high | RW, Bash, Web (+WebSearch), Docs |
| `visual-designer` | Original SVG icons, logos, design tokens, thumbnails | Bench writer | opus | high | RW, Bash, Web |
| `data-analyst` | SQL, spreadsheets, dashboards, privacy-safe analytics | Bench writer | sonnet | high | RW, Bash, Web, Docs |

The roster is 1 lead, 11 core writers, 9 core reviewers and 5 bench writers. Every writer has at least one reviewer
(`security-auditor` writes its own fixes, and an independent `code-reviewer` checks them); the pairing by project type
is the table in `rules/lead-team.md`. The bench writers are called only when a project needs them. At most 21 agents
run at once. Every agent names its model and effort explicitly (only `project-lead` inherits the session's), so a session that runs on a dearer or cheaper model
does not silently change the whole team; the lead may lower or raise them per task.

## The four guards

A guard is a small script that Claude Code runs as a hook: three of them before a tool call, where a guard can refuse
the call and tell the agent why, and one at session start. **A guard is a backstop, not a wall:** what it misses is still forbidden by the written rule, and none of them
replaces your own review. Each script's header lists exactly what it sees and what it does not; the summary:

| Guard | Stops | Does NOT see |
|---|---|---|
| `guard.ps1` (device and build guard) | An `adb` command that names no device; a Gradle task that installs to or runs on every connected device; a device it cannot read from the command; a Gradle build, lint, test, clean or install that does not run inside the build lock of `lock.ps1`. For a sub-agent also: anything but reading on a physical device, and stopping every build daemon on the machine. | Commands hidden in script files, `python -c`, `flutter`, `react-native`, `fastboot`, an encoded PowerShell command; a build started from a script file; other build tools than Gradle; commands that mention none of the words its filter starts it for. A side session counts as a main session. A throw-away project under the temp folder is free. |
| `agent-guard.ps1` (roster guard) | An agent launch whose type is not one of the agent files in `~/.claude/agents`: a generic agent, a plugin's agent, a launch that names no type, a fork of the session. | Agents started by a workflow script or by a skill that runs in its own agent. |
| `delete-guard.ps1` (delete guard) | A delete command whose target is, as a whole: a drive, your user folder or one of its own folders (Documents, Desktop, ...), the Claude setup, the backup folder, a folder you listed in `~/.claude/protected-folders.txt`, a project folder (one with `.git`, `CLAUDE.md` or `.claude`), its `.git` folder, or a folder that holds a project. | Targets read from a file or made by another program, a script file that deletes, a move, code in another language that does not name its folder literally, many files deleted one by one. A folder without git, without Claude's files and that no session has worked in is not known as a project. |
| `session-check.ps1` (session check) | Nothing: at session start it runs the rules check, reads the last backup run's report and refreshes the backup. It speaks only when something is off. | Anything that happens after the session started. |

How they fail:

- The three guards that run before a tool call are registered with `"onFailure": "block"`: a guard that cannot start,
  ends with an error or is cut off at its time limit **stops the call** instead of letting it through unchecked. This
  needs **Claude Code v2.1.295 or later** ([hooks reference](https://code.claude.com/docs/en/hooks)); on an older
  version such a failure lets the call through.
- Every guard has a time limit of 30 seconds (`"timeout": 30`).
- A guard that runs but cannot read or parse a call gives no decision: the normal permission flow goes on. A bug inside
  a guard must not block every command.
- A refusal is to be followed. The rules tell every agent never to re-word a command to get past a guard.

Each guard has a test file next to it (`hooks/*.tests.ps1`); run it after any change to a guard. `tools/rules-check.ps1`
proves that each guard is registered so that it really runs.

**Platform:** the guards and tools are PowerShell 7 scripts, written for and tested on **Windows** only. The device and
build guard concerns `adb` and **every Gradle build, Android or not**; if you use neither, the only thing it refuses is a sub-agent
stopping every Java process on the PC.
If you use Gradle, name a shared lock folder in the project's own `CLAUDE.md` (an existing folder outside the project),
because the guard lets a build through only when it runs through `tools/lock.ps1` with the lock `<project>-build`
(the header of `lock.ps1` shows the call).

## Who is "the owner"?

**The owner is you**: the person the agents work for. Every rule that says "the owner" describes you. The `CLAUDE.md`
in this repository has an **Owner Profile** near its top that you fill in once:

| Owner Profile field | What to write | Example (made-up person) |
|---|---|---|
| Owner name (`{{OWNER_NAME}}`) | Your name | Ayşe Yılmaz |
| Communication language (`{{LANGUAGE}}`) | The language you want replies, summaries and reports in | Turkish |
| Country and time zone (`{{COUNTRY}}`, `{{TIMEZONE}}`) | Where you are; used for localisation, store and payment setups | Türkiye, UTC+3 |
| Legal modules (`{{LEGAL_MODULES}}`) | The laws that apply to your projects | Türkiye + EU, or your own country |
| Test devices (`{{TEST_DEVICES}}`) | Phones and emulators, which one is your daily device; write "none" if you have none | Pixel 8 (adb serial number) |
| Image and video tool (`{{IMAGE_TOOL}}`) | The tool you use to make pictures Claude asks for; write "none" if you have none | any image generator you use |

Filling in these fields for your own use is not against the licence (CC BY-ND 4.0). Because every sentence of the rules
is in the rule inventory, the six profile lines have to be recorded once after you filled them in; step 3 of the quick
start does that.

## Quick start

Needs [Claude Code](https://docs.claude.com/en/docs/claude-code) (v2.1.295 or later for the guards' "block on failure").
The guards and tools also need **Windows and [PowerShell 7](https://learn.microsoft.com/powershell/)** (`pwsh`). On
macOS or Linux you can use the rules and the agents (plain Markdown); leave the hooks block out there.

The files go to `~/.claude/` (`CLAUDE.md`, `rules/`, `agents/`, `hooks/`, `tools/`, `lessons.md`,
`protected-folders.txt`). **This overwrites files with the same names in `~/.claude`: back them up first** (the commands
below do it). If you install over an earlier version, keep your own `lessons.md` and `protected-folders.txt` from that
backup and fill in the Owner Profile again.

### 1. Get the files

**Option A: one download.** Download
**[claude-code-expert-team.zip](https://github.com/eLeNDeS59/claude-code-expert-team/releases/latest/download/claude-code-expert-team.zip)**
(latest release). It holds a ready `.claude` folder with everything above; `settings.example.json`, `LICENSE` and
`INSTALL.txt` sit next to it. Back up your own `~/.claude` first, then extract the zip into your home folder
(`C:\Users\<you>` on Windows, `~` on macOS/Linux) so its `.claude` folder merges with yours. On macOS/Linux use
`unzip claude-code-expert-team.zip -d ~` (dragging the folder in Finder offers to replace your whole `.claude`).
`INSTALL.txt` says the same in English and Turkish.

**Option B: from the repository.** Windows (PowerShell 7):

```powershell
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
$bk = "$HOME\.claude-backup-$(Get-Date -Format yyyyMMdd-HHmmss)"; New-Item -ItemType Directory $bk | Out-Null
foreach ($p in 'CLAUDE.md','rules','agents','hooks','tools','lessons.md','protected-folders.txt','settings.json') { if (Test-Path "$HOME\.claude\$p") { Copy-Item "$HOME\.claude\$p" $bk -Recurse } }
foreach ($d in 'rules','agents','hooks','tools') { New-Item -ItemType Directory -Force "$HOME\.claude\$d" | Out-Null; Copy-Item ".\$d\*" "$HOME\.claude\$d\" -Force }
Copy-Item .\CLAUDE.md "$HOME\.claude\CLAUDE.md" -Force
foreach ($f in 'lessons.md','protected-folders.txt') { if (-not (Test-Path "$HOME\.claude\$f")) { Copy-Item ".\$f" "$HOME\.claude\$f" } }
```

The folder `~\.claude-backup-<time>` it makes holds your `settings.json` with any keys in it: delete it once the new
setup works.

macOS / Linux (rules and agents only):

```bash
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
bk=~/.claude-backup-$(date +%Y%m%d-%H%M%S); mkdir -p "$bk"
for p in CLAUDE.md rules agents lessons.md; do [ -e ~/.claude/$p ] && cp -R ~/.claude/$p "$bk"/; done
mkdir -p ~/.claude/rules ~/.claude/agents
cp rules/*.md ~/.claude/rules/
cp agents/*.md ~/.claude/agents/
cp CLAUDE.md ~/.claude/CLAUDE.md
[ -e ~/.claude/lessons.md ] || cp lessons.md ~/.claude/lessons.md
```

### 2. Switch the guards on (Windows)

**Before you switch them on:**

- The setup expects exactly these 26 agents and these ten rule files in `~/.claude`. If you already keep agents or rule
  files of your own there, the rules check lists them as problems at every session start, and the roster guard refuses
  every agent that has no file in `~/.claude/agents` (a project's own agents and plugin agents included). Keep your own
  rule files in a project's `.claude/rules`; if you need your own agents, leave the roster guard and the session check
  out.
- If you downloaded the zip with a browser, Windows marks the scripts as downloaded and PowerShell refuses to run
  them. Take the mark off once:

```powershell
Get-ChildItem "$HOME\.claude\hooks","$HOME\.claude\tools" -Filter *.ps1 | Unblock-File
```

The guards run only when your `~/.claude/settings.json` names them, each with its **full path**. The check prints the
exact block for your own folder:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1" -ExpectedHooks
```

Put what it prints into the `"hooks"` block of your `~/.claude/settings.json` (merge it with hooks you already have; do
not overwrite your file; if you have no settings file yet, create it as `{ "hooks": <what the command printed> }`). `settings.example.json` shows the same block with the made-up path `C:/Users/YOU/.claude/...`
and the optional permission rules of the next section. Then run the check itself; it must end with
`RULES CHECK PASSED (26 agents)`:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1"
```

If Claude suddenly cannot run commands or start agents after this step, a guard cannot start (a wrong path, a script
that is still marked as downloaded): take the `hooks` block out of `settings.json`, start a new session, and do this
step again.

### 3. Fill in the Owner Profile

Start a **new** Claude Code session (rules, agents and guards count only from a new session) and tell Claude, in your
own words and with your own values:

> Fill in my Owner Profile in ~/.claude/CLAUDE.md: name ..., language ..., country ..., time zone ..., legal modules
> ..., test devices ..., image tool .... Record the six changed lines in the rule inventory, put the new pin into the
> rules check, and run the rules check.

Claude edits the six lines, records each with `rules-inventory.ps1 -Reword`, replaces the pin line in
`rules-check.ps1` with the one `rules-inventory.ps1 -Pin` prints, and runs the check. By hand it is the same steps; the
header of `tools/rules-inventory.ps1` lists the commands. Between the edit and the recording the rules check reports
the six lines as changed; that is the inventory working as intended. On macOS/Linux, where the tools do not run, just
fill in the six values; there is nothing to record.

### 4. Optional: environment check

It only reads and prints; it installs nothing, and its advice is `winget`-based:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\env-check.ps1" -Profile common
```

## Safety settings

`settings.example.json` holds two blocks for Claude Code: `permissions` (optional) and `hooks` (the guards of step 2).
It does not contain plugins, marketplaces or any personal key.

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

## Customize

You can adapt the copy you download for your own use, starting with the Owner Profile; see
[docs/customize.md](docs/customize.md). The project is published as-is: no issues, discussions or pull requests, see
[CONTRIBUTING.md](CONTRIBUTING.md).

## FAQ

**Why so many approval gates?** Agents work fast and can change a lot in minutes. Commits, pushes, deletions, e-mails
and uploads are hard or impossible to undo, so each one waits for your explicit yes. Anything reversible and routine
(reading, tests, local edits) does not wait.

**How are the model and effort chosen?** Per agent, in its frontmatter (`model:` and `effort:`), and the same defaults
are written in the tiering rule of `rules/lead-team.md`: `fable` for `security-auditor` and `legal-ip-advisor` (a miss
there means a breach or a fine), `opus` for code that ships, its review, release engineering and design, `sonnet` for
well-scoped work from a precise brief. The lead lowers a tier for mechanical work a tool proves and raises it for what
is costly when wrong. If your Claude Code has no model called `fable`, ask Claude to change those two agents to `opus`
in their frontmatter and in the tiering rule, and to record the change in the rule inventory (the rules check compares
the two places).

**Can I change it?** You can adapt the copy you download for your own use as you like (the Owner Profile included). You
cannot publish a modified version (CC BY-ND 4.0). The original repository on GitHub is updated only by the maintainer.

**Is it enforced?** The rules themselves are instructions that Claude reads; results depend on the model and on you
reading the reports. The guards and the optional permission settings do stop the calls they recognise, but each has
blind spots (see "The four guards" and "Safety settings"). Neither replaces your own review.

**What does it allow Claude to do on its own?** The standing approval in section 1 lets Claude install tools and
add MCP servers or skills from official sources without asking, never anything needing your passwords, tokens or
payment, and it must tell you in one line. The lead also decides which code and files are removed (it tells you in one
line, and everything stays recoverable from git), and after an agent's mistake it may add a rule, change an agent file
or add a guard in your `~/.claude` and tell you afterwards (`rules/upkeep.md`, Lessons Loop). Read `CLAUDE.md` before
you install it.

**Does it only work on Windows?** The rules and agents are plain Markdown and do not depend on the OS. The guards and
the tools are PowerShell 7 scripts written for and tested on Windows only. Without them the written rules still apply,
but nothing checks them automatically, and the rules name tools (`lock.ps1`, `rules-check.ps1`) you would not have.

**The rules check fails after I edited a rule. Why?** Every sentence is in the rule inventory. Put the text back, or
record the change (`rules-inventory.ps1 -Reword`, `-Retire`, `-Move` or `-Add`, each with a reason) and replace the pin
line in `rules-check.ps1` with the one `-Pin` prints. Asking Claude to "record my rule change in the inventory and pin
it" does the same.

## Licence

Licensed under [Creative Commons Attribution-NoDerivatives 4.0 International (CC BY-ND 4.0)](LICENSE). You may
share it, also commercially, with credit; you may not publish modified versions.

The same licence covers the scripts: you may edit and run your own copy, but not make an edited copy public (a public
dotfiles repository included); CC BY-ND is not a software licence and grants no patent or trademark rights. When you
share the unmodified files, name the project, link to this repository and to the licence, and keep the notices.

Not legal advice: the legal module is an incomplete example and may be out of date, an AI's answer about law can be
wrong, and you remain responsible for your own compliance. The rule that agents do not refer you to a lawyer is the
author's personal working preference; change it if you want that advice, and have a qualified person review anything
you rely on, publish, sign or file.

Everything here, the scripts included, is provided as-is and as-available, without warranty, and to the extent the law
allows the author is not liable for damage from its use (section 5 of the [licence](LICENSE)); read a guard's header
before you rely on it.
