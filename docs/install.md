# Install: the full quick start

English | [Türkçe](install.tr.md)

[Back to the front page](../README.md)

The front page holds the short version. This page holds every option, every warning and what to do when a step fails.

- [What you need](#what-you-need)
- [1. Get the files](#1-get-the-files)
- [2. Switch the guards on (Windows)](#2-switch-the-guards-on-windows)
- [3. Meet the lead](#3-meet-the-lead)
- [4. Optional: environment check](#4-optional-environment-check)
- [Who is "the owner"?](#who-is-the-owner)

## What you need

Needs [Claude Code](https://docs.claude.com/en/docs/claude-code) (v2.1.295 or later for the guards' "block on failure").
The guards and tools also need **Windows and [PowerShell 7](https://learn.microsoft.com/powershell/)** (`pwsh`). On
macOS or Linux you can use the rules, the agents and the skill (plain Markdown); leave the hooks block out there.

The files go to `~/.claude/` (`CLAUDE.md`, `rules/`, `agents/`, `hooks/`, `tools/`, `skills/`, `lessons.md`,
`protected-folders.txt`). **This overwrites files with the same names in `~/.claude`: back them up first** (the commands
below do it; a skill of your own named `expert-brief` too; your other skills are not touched). If you install over an earlier version, keep your own `lessons.md` and `protected-folders.txt` from that
backup; the lead will ask for the Owner Profile again. Coming from 1.5.0: back up `~/.claude`, extract the new package
over it (the new `skills/expert-brief` folder comes with it), on Windows take the download mark off the scripts again
(`Get-ChildItem "$HOME\.claude\hooks","$HOME\.claude\tools" -Filter *.ps1 | Unblock-File`; without this the guards cannot
start and Claude's commands are refused), then run the rules check of [step 2](#2-switch-the-guards-on-windows). It will
name the session check, because its registration changed: print the block with `-ExpectedHooks` and put what it prints
into the `"hooks"` block of your `~/.claude/settings.json` in place of the old one (keep other hooks of your own next to
it; do not overwrite your file), as step 2 shows. Run the rules check again, then start a new session; rules count only
in sessions started afterwards.

## 1. Get the files

### Option A: one download

Download
**[claude-code-expert-team.zip](https://github.com/eLeNDeS59/claude-code-expert-team/releases/latest/download/claude-code-expert-team.zip)**
(latest release). It holds a ready `.claude` folder with everything above; `settings.example.json`, `LICENSE` and
`INSTALL.txt` sit next to it. Back up your own `~/.claude` first, then extract the zip into your home folder
(`C:\Users\<you>` on Windows, `~` on macOS/Linux) so its `.claude` folder merges with yours. On macOS/Linux use
`unzip claude-code-expert-team.zip -d ~` (dragging the folder in Finder offers to replace your whole `.claude`).
`INSTALL.txt` says the same in English and Turkish.

### Option B: from the repository

Windows (PowerShell 7):

```powershell
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
$bk = "$HOME\.claude-backup-$(Get-Date -Format yyyyMMdd-HHmmss)"; New-Item -ItemType Directory $bk | Out-Null
foreach ($p in 'CLAUDE.md','rules','agents','hooks','tools','skills','lessons.md','protected-folders.txt','settings.json') { if (Test-Path "$HOME\.claude\$p") { Copy-Item "$HOME\.claude\$p" $bk -Recurse } }
foreach ($d in 'rules','agents','hooks','tools','skills') { New-Item -ItemType Directory -Force "$HOME\.claude\$d" | Out-Null; Copy-Item ".\$d\*" "$HOME\.claude\$d\" -Recurse -Force }
Copy-Item .\CLAUDE.md "$HOME\.claude\CLAUDE.md" -Force
foreach ($f in 'lessons.md','protected-folders.txt') { if (-not (Test-Path "$HOME\.claude\$f")) { Copy-Item ".\$f" "$HOME\.claude\$f" } }
```

The folder `~\.claude-backup-<time>` it makes holds your `settings.json` with any keys in it: delete it once the new
setup works.

macOS / Linux (rules, agents and the skill only):

```bash
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
bk=~/.claude-backup-$(date +%Y%m%d-%H%M%S); mkdir -p "$bk"
for p in CLAUDE.md rules agents skills lessons.md; do [ -e ~/.claude/$p ] && cp -R ~/.claude/$p "$bk"/; done
mkdir -p ~/.claude/rules ~/.claude/agents ~/.claude/skills
cp rules/*.md ~/.claude/rules/
cp agents/*.md ~/.claude/agents/
cp -R skills/expert-brief ~/.claude/skills/
cp CLAUDE.md ~/.claude/CLAUDE.md
[ -e ~/.claude/lessons.md ] || cp lessons.md ~/.claude/lessons.md
```

## 2. Switch the guards on (Windows)

**Before you switch them on:**

- The setup expects exactly these 26 agents and these 12 rule files in `~/.claude`. If you already keep agents or rule
  files of your own there, the rules check lists them as problems at every session start, and the roster guard refuses
  every agent that has no file in `~/.claude/agents` (a project's own agents and plugin agents included). Keep your own
  rule files in a project's `.claude/rules`; if you need your own agents, leave the roster guard and the session check
  out.
- The session check also makes a backup package of your setup by itself. Read
  [Backup: what happens by itself](safety-and-backup.md#backup-what-happens-by-itself) first.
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
not overwrite your file; if you have no settings file yet, create it as `{ "hooks": <what the command printed> }`).
Coming from 1.3.0 or older: first take out every old handler that starts `guard.ps1` or `delete-guard.ps1` (there
were dozens, each with an `"if"`); the printed block is their whole registration now, and the rules check refuses a
file that still holds the old ones next to it.
[`settings.example.json`](../settings.example.json) shows the same block with the made-up path
`C:/Users/YOU/.claude/...` and the optional permission rules of
[Safety settings](safety-and-backup.md#safety-settings). Then run the check itself; it must end with
`RULES CHECK PASSED (26 agents)`:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1"
```

If Claude suddenly cannot run commands or start agents after this step, a guard cannot start (a wrong path, a script
that is still marked as downloaded): take the `hooks` block out of `settings.json`, start a new session, and do this
step again.

What each guard stops and what it does not see: [guards.md](guards.md).

## 3. Meet the lead

Start a **new** Claude Code session (rules, agents and guards count only from a new session) and say what you want to
do, or just say hello. Because the Owner Profile is still empty, the lead introduces itself and **asks your name**;
then, in one short list, your country, your test phones and emulators (and which one you use every day) and the tool
you make pictures and videos with ("none" is a fine answer). It takes the language from the way you write and the time
zone from your PC's clock, sets the legal modules from your country, and tells you what it took so that you can
correct it. The work you came for is not held up by this, and if you do not want to give a value, say so: the lead
writes `not given` and does not ask again.

The lead writes your answers into the Owner Profile of your own `~/.claude/CLAUDE.md` (Claude Code may ask you to allow
the edit in `~/.claude`; say yes), records the changed lines in the
rule inventory (`rules-inventory.ps1 -Reword`), replaces the pin line in `rules-check.ps1` with the one
`rules-inventory.ps1 -Pin` prints, and runs the rules check. From then on the rules carry your name; they count fully
from the next new session. Your name is written only into your own copy: that file, the rule inventory next to it and
your local backup package. Like all your rules, Claude reads it in every session. The rule tells the lead never to copy
the profile into a repository, a public page or a brief for an outside service.

If you would rather fill it in yourself, replace the `{{...}}` values by hand and ask Claude to "record my Owner
Profile in the rule inventory and pin it" (the header of `tools/rules-inventory.ps1` lists the commands). Keep each
value short and on one line, with no full stop, backtick or braces inside (a full stop splits the line for the rule
inventory): the core has a size limit. On macOS/Linux, where the tools do not run, there is nothing to record.

## 4. Optional: environment check

It only reads and prints; it installs nothing, and its advice is `winget`-based:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\env-check.ps1" -Profile common
```

## Who is "the owner"?

**The owner is you**: the person the agents work for. Every rule that says "the owner" describes you. The `CLAUDE.md`
in this repository has an **Owner Profile** near its top. Nobody's name is in the published file: at your first session
the lead introduces itself, asks your name and the few things it cannot see for itself, and writes them into the
profile of **your own copy**. These are the fields:

| Owner Profile field | What goes there | Example (made-up person) |
|---|---|---|
| Owner name (`{{OWNER_NAME}}`) | Your name | Ayşe Yılmaz |
| Communication language (`{{LANGUAGE}}`) | The language of replies, summaries and reports; the lead takes the one you write in | Turkish |
| Country and time zone (`{{COUNTRY}}`, `{{TIMEZONE}}`) | Where you are (the lead asks the country and reads the time zone from the PC's clock); used for localisation, store and payment setups | Türkiye, UTC+3 |
| Legal modules (`{{LEGAL_MODULES}}`) | The laws that apply to your projects; the lead sets them from your country | Türkiye + EU, or your own country |
| Test devices (`{{TEST_DEVICES}}`) | Phones and emulators, which one is your daily device; "none" if you have none | a phone (adb serial number) |
| Image and video tool (`{{IMAGE_TOOL}}`) | The tool you use to make pictures and videos; "none" if you have none | any image generator you use |

Filling in these fields for your own use is not against the licence (CC BY-ND 4.0). Because every sentence of the rules
is in the rule inventory, the lead records the changed profile lines after it wrote them; [step 3](#3-meet-the-lead)
says what you will see.

More ways to adapt your copy: [customize.md](customize.md).
