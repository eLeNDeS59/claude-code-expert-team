<p align="center">
  <img src="docs/assets/banner.svg" alt="Claude Code Expert Team: Plain words in. Expert work out. A stone gate built from one stone per specialist, resting on four guards, with the lead in its lit opening." width="100%">
</p>

# Claude Code Expert Team

A ready-made CLAUDE.md, 26 Claude Code subagents, 4 guard hooks and 1 skill, for building apps and websites in plain words.

[![License: CC BY-ND 4.0](https://img.shields.io/badge/License-CC%20BY--ND%204.0-lightgrey.svg)](LICENSE)
[![Version 1.6.0](https://img.shields.io/badge/version-1.6.0-blue.svg)](CHANGELOG.md)
[![26 agents](https://img.shields.io/badge/agents-26-6f42c1.svg)](docs/team.md)
[![12 rule files](https://img.shields.io/badge/rule%20files-12-6f42c1.svg)](rules)
[![4 guards](https://img.shields.io/badge/guards-4-6f42c1.svg)](docs/guards.md)
[![Guards and tools: Windows and PowerShell 7](https://img.shields.io/badge/guards%20%26%20tools-Windows%20%2B%20PowerShell%207-0078d4.svg)](docs/install.md#what-you-need)

English | [Türkçe](README.tr.md)

**Say what you want in everyday words. A team of 26 agents plans it, builds it and checks it, and the rules forbid any
agent to show you its work as finished before another one has looked.**

Independent, unofficial project: not affiliated with, endorsed by or sponsored by Anthropic.

You do not need to be a programmer, and you do not need the jargon. You say "make this screen nicer"; the lead agent
writes the brief a specialist would write, picks the right agents and reports back in plain words. It is a folder of
rules, agents, a skill and small guard scripts that you copy into `~/.claude`.

[Quick start](#quick-start) · [How it works](#how-a-request-flows) · [The guards](#the-four-guards) ·
[The team](#the-team) · [FAQ](#faq) · [Status](#status)

## What you can stop putting up with

| You may know this | What the rules ask for instead |
|---|---|
| **Features that vanish.** An error gets "fixed", and a button you liked is gone. | The cause is repaired. A fix may never delete, empty or switch off what your app does just to turn a test green. If there is no other way, the agent stops and you are told what would go away. ([rule](rules/builds-and-locks.md)) |
| **Surprise bills.** A free plan turns into an invoice. | Before a service that can cost money is connected, you hear the monthly estimate and the most you can lose, and the lead waits for your yes. If there is no ceiling, it says so. ([rule](rules/paid-services.md)) |
| **"Done" that is not done.** | Every "done" comes with its evidence. An agent that did not make the work looks at the real result first, and the report says what nobody checked. ([rule](rules/features-and-screens.md)) |
| **"Great idea!" every single time.** | An honest verdict before work starts: good, middling or poor, why, the biggest risk, and a better way if there is one. The choice stays yours. ([rule](CLAUDE.md)) |
| **"That is not what I meant."** You say it in a few words, the simplest version gets built, and you correct it three times. | Before anything is made, the lead works out what you mean as a specialist would, never starts from the simplest version by default, and says it back in one plain line. Small work then goes on at once; you can stop it. ([rule](rules/lead-brief.md)) |
| **An app that only looks right on one phone.** | Phones, tablets and foldables alike, from the first sketch of every mobile app, game or book. ([rule](rules/android-ios.md)) |
| **Every test is green and you still find the flaw yourself.** | What you asked for is kept as numbered promises, each with a test that uses the product as you would, or marked "by hand" where no machine can judge it. Before a bigger piece of work is called done, a fresh reviewer who never saw the code tries them, and the report gives the counts. ([rule](rules/features-and-screens.md)) |

### New in 1.6.0

- **A build order first.** Before the first file of a new product or a bigger feature, the plan says what is built in
  which order and why: what is stored and who may see it, then one thin path that works from end to end, then the
  features, each complete.
- **Promises and a blind run.** Each yes-or-no check that says what a user can do, see or get is kept and tested from
  outside; a reviewer who never saw the code tries them.
- **Every row has an owner.** Where your app reaches a database directly, the database's own access rules decide who
  sees what, closed unless opened, and a kept test proves it.
- **A new skill for the lead.** `expert-brief` holds how the lead carries out the eight steps and checks its own work.
  You do not have to type anything.

### Also new in 1.5.0

- **Understood like a specialist.** Eight short steps before anything is made or changed, for every request, the
  smallest too.
- **The lead's own ideas.** At most three numbered ideas for a missing feature; nothing is built before you pick it.

Everything else in the box: [docs/features.md](docs/features.md). What changed: [CHANGELOG.md](CHANGELOG.md).

## How a request flows

```mermaid
flowchart TD
    A["You, in everyday words"] --> B["The lead gives an honest view<br/>and writes an expert brief"]
    B -->|"small fix"| D["Writer agents build it"]
    B -->|"bigger feature"| C["Plan and sketch"]
    C -->|"your yes"| D
    D --> E["Second pair of eyes:<br/>an agent that did not make it"]
    E -->|"serious finding, up to 3 rounds"| D
    E --> F["You see a picture first"]
    F -->|"your OK"| G["Full tests, whole-app tour,<br/>finger test"]
    G --> H["Install on your test device"]
    H -->|"your yes"| I["Commit"]
    I -->|"a fresh yes"| J["Push or publish"]
```

The long version, step by step: [docs/how-it-works.md](docs/how-it-works.md).

## Quick start

You need [Claude Code](https://docs.claude.com/en/docs/claude-code) (v2.1.295 or later) and, for the guards and tools,
Windows with [PowerShell 7](https://learn.microsoft.com/powershell/). On macOS or Linux you can use the rules,
agents and the skill: [those commands are here](docs/install.md#option-b-from-the-repository). Read [`CLAUDE.md`](CLAUDE.md) before
you install it; it decides how Claude works in all your projects.

**1. Get the files.** No git needed:

- **Back up.** Copy your own `.claude` folder (`C:\Users\<you>\.claude`), if you have one, to a safe place: the next step
  replaces files of the same name in it.
- **Unpack.** Extract the
  [zip of the latest release](https://github.com/eLeNDeS59/claude-code-expert-team/releases/latest/download/claude-code-expert-team.zip)
  into your home folder (`C:\Users\<you>`), so that its `.claude` folder merges with yours. If you had your own
  `lessons.md` or `protected-folders.txt` there, put them back from the copy. ([details](docs/install.md#option-a-one-download))
- **Unblock.** Windows marks downloaded scripts and PowerShell refuses to run them:
  [take the mark off once](docs/install.md#2-switch-the-guards-on-windows) before step 2.

<details>
<summary><b>With git instead (PowerShell 7)</b></summary>

This replaces files of the same name in `~/.claude`; the commands save your old ones first.

```powershell
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
$bk = "$HOME\.claude-backup-$(Get-Date -Format yyyyMMdd-HHmmss)"; New-Item -ItemType Directory $bk | Out-Null
foreach ($p in 'CLAUDE.md','rules','agents','hooks','tools','skills','lessons.md','protected-folders.txt','settings.json') { if (Test-Path "$HOME\.claude\$p") { Copy-Item "$HOME\.claude\$p" $bk -Recurse } }
foreach ($d in 'rules','agents','hooks','tools','skills') { New-Item -ItemType Directory -Force "$HOME\.claude\$d" | Out-Null; Copy-Item ".\$d\*" "$HOME\.claude\$d\" -Recurse -Force }
Copy-Item .\CLAUDE.md "$HOME\.claude\CLAUDE.md" -Force
foreach ($f in 'lessons.md','protected-folders.txt') { if (-not (Test-Path "$HOME\.claude\$f")) { Copy-Item ".\$f" "$HOME\.claude\$f" } }
```

The copy of your old files is the folder `~\.claude-backup-<time>`.

</details>

Either way, the copy of your old files can hold keys from your settings: delete it once the new setup works.

**2. Switch the guards on.** The first command prints a block; merge it into `"hooks"` in your
`~/.claude/settings.json`. Then run the second one. It must end with `RULES CHECK PASSED (26 agents)`. Coming from
1.3.0 or older, take out the old guard handlers first ([details](docs/install.md#2-switch-the-guards-on-windows)).

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1" -ExpectedHooks
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1"
```

> **Read first if one of these is you.** You keep your own agents or rule files in `~/.claude`: the roster guard will
> refuse agents it does not know ([details](docs/install.md#2-switch-the-guards-on-windows)). Your Documents folder is
> synced to a cloud: the session check writes an unencrypted backup of your setup there
> ([details](docs/safety-and-backup.md#backup-what-happens-by-itself)). You use Gradle: name a shared lock folder in the
> project's own `CLAUDE.md` first, because the guard lets Claude's builds through only under the build lock
> ([details](docs/guards.md#platform)).

**3. Meet the lead.** Start a **new** Claude Code session and say hello, or say what you want built. The lead introduces
itself, asks your name and a few short questions, and gets to work. Wherever the rules say "the owner", they mean you.

Something went wrong, or you want every detail? [docs/install.md](docs/install.md)

## The four guards

Rules can be forgotten, so four small scripts watch for the costly slips. Three can refuse a command before it runs.

| Guard | What it stops |
|---|---|
| `delete-guard.ps1` | Deleting a whole project, a drive, your Documents or Desktop, the Claude setup, or a folder you put on its list |
| `guard.ps1` | A phone command that does not name its phone, an install to every connected device, any Gradle build, lint, test, clean or install that Claude starts outside the shared build lock ([details](docs/guards.md#platform)) |
| `agent-guard.ps1` | Starting an agent that is not on the roster |
| `session-check.ps1` | Stops nothing; at session start it checks the rules and refreshes the backup; it hands the lead its working method at every start, resume and fork of a main session, and again after a compaction (not after /clear); it speaks up only when something is off |

A guard is a backstop, not a wall. Each one has blind spots, and they are listed openly:
[docs/guards.md](docs/guards.md).

## The team

One lead, 11 core writers, 9 core reviewers and 5 bench writers who join only when a project needs them.

<details>
<summary><b>Meet all 26 agents</b></summary>

| Group | Agents |
|---|---|
| **Lead** | `project-lead` writes the brief, picks the team, holds the approval gates |
| **App and web writers** | `android-developer`, `ios-developer`, `web-developer`, `backend-developer`, `ai-ml-engineer` |
| **Test, data and release writers** | `test-engineer`, `data-asset-engineer`, `devops-engineer` |
| **Text writers** | `localization-ux-writer` (app copy, translations), `docs-writer` (documentation) |
| **Red team** | `security-auditor` attacks your own app, fixes what it finds, keeps the attack as a test |
| **Quality reviewers** | `code-reviewer`, `qa-accessibility-lead`, `performance-optimizer`, `release-git-manager` |
| **Design and legal reviewers** | `ui-ux-architect` (wireframes before code), `legal-ip-advisor` (licences, privacy, trademarks) |
| **Store and market reviewers** | `mobile-store-specialist`, `competitor-analyst`, `growth-aso-seo` |
| **Bench writers** | `content-writer`, `video-producer`, `game-developer`, `visual-designer`, `data-analyst` |

</details>

Roles, models, effort and tools of each agent: [docs/team.md](docs/team.md).

## Safety settings and backup

- **Optional permission rules.** [`settings.example.json`](settings.example.json) makes Claude ask before commits,
  pushes and releases, and denies it secret files, force pushes and git commands that destroy work.
- **Backup by itself.** With the session check on, your setup is packed into `Documents\Claude-Backup` when it changes.
  Known secret values are taken out as far as a tool can tell; the zip is not encrypted.

What they cover and what they cannot promise: [docs/safety-and-backup.md](docs/safety-and-backup.md).

## Status

- Version 1.6.0. Scripts check that the rule text is intact and test the guards; reviews read the rest.
- The rules added in 1.4.0 and 1.5.0 were reviewed by agents that did not write them. The trial below used some of them:
  the lead saying back what it understood, the question about the level, the second pair of eyes, the three review rounds
  and the row for a service that can cost money (written, but never confirmed with a picture of the plan). Not tried in a
  live project yet: the first meeting, the rule for phones, tablets and foldables, the finger test and the lead's own
  ideas.
- The rules 1.6.0 started with were tried once in a live job, a one-page product that a fresh session built from one
  plain sentence: the build order, "nobody told me", the promise list and the blind run. "Every row has an owner" was
  tried only in part: the platform the page lives in sets its own access rules, so none were written, and there was no
  second account to test them with. The blind run found two blocking flaws while all 74 tests were green, and later a
  third one that a fix had brought in.
- That trial also showed the cost: about three hours, five agents and about 1.3 million tokens for one page, and a first
  delivery that needed three review rounds; the fixes after the third round were checked by tests only.
- Written because of that trial and not tried in a live job yet: the lighter size for a one-page product, the new order
  of tests, review and blind run in Medium work, the sentences on a plan you already pay for, on a page in a browser and
  on a platform that sets its own access rules, and the `expert-brief` skill.
  In a first measurement with three fresh sessions the lead did not load the skill by itself, nor after a rule
  told it to read the skill's file. The session check now puts the text into every main session, and in one fresh
  session it was there from the start. Whether the lead then follows it in the later steps of a job is not yet measured.
- Rules are instructions that a model reads. They make good work more likely; they do not guarantee it. Keep reading the
  reports.

## FAQ

**Do I have to read code?** No. Questions and reports describe what you would see or lose: a screen, a button, your data.
If you do read code, change that one rule.

**Will it do things without asking me?** Some. It may install tools from official sources, never with your passwords or
payment, and the lead decides which code is removed; it tells you in one line each time. Commits, pushes, e-mails and
store uploads wait for your yes. [The full list](docs/faq.md#what-does-it-allow-claude-to-do-on-its-own)

**Does it cost anything?** The files are free. The agents run on your own Claude plan, and a team with reviews uses more
of it than one quick answer.

**Can I change it?** Yes, your own copy, as you like: [docs/customize.md](docs/customize.md). You may not publish a
modified version.

More answers, on models, macOS and Linux, and the rules check: [docs/faq.md](docs/faq.md). The project is published
as-is: no issues, discussions or pull requests, see [CONTRIBUTING.md](CONTRIBUTING.md).

## If this saves you an evening

A star helps the next person find it. Thank you.

## Licence

This is an independent project, not affiliated with, sponsored or endorsed by Anthropic, Rick Dakan or Joseph Feller.
Claude, Claude Code, Claude Academy and Anthropic are named only to identify the products and sources referred to.

Claude, Claude Code and Anthropic are trademarks of Anthropic, PBC; other names belong to their owners.

Licensed under [Creative Commons Attribution-NoDerivatives 4.0 International (CC BY-ND 4.0)](LICENSE). You may
share it, also commercially, with credit; you may not publish modified versions. The licence covers only this project's
own material; third-party names, and the courses and pages linked to, remain with their owners and under their own terms.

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
