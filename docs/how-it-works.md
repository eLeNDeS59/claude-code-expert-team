# How it works

English | [Türkçe](how-it-works.tr.md)

## The pieces

- **`CLAUDE.md`** goes to `~/.claude/CLAUDE.md`. It is the core of the constitution, the part Claude reads in every
  project: the Owner Profile, guardrails, the execution workflow, the team rules, the finish order and the settings
  watch. It is kept short on purpose (the rules check holds it under 26,000 characters), because every session and
  every sub-agent loads all of it every time. A project can add its own `CLAUDE.md`; where the two differ, the
  stricter rule wins.
- **`rules/*.md`** go to `~/.claude/rules/`. Twelve rule files that bind exactly like the core but load only where they
  apply: `android-ios.md`, `web-php.md`, `builds-and-locks.md`, `copies-and-claims.md`, `features-and-screens.md`,
  `legal-licences.md`, `paid-services.md`, `encryption.md`, `lead-brief.md`, `lead-team.md`, `skills-plugins.md` and `upkeep.md`. Each
  starts with a `paths:` list; Claude Code loads the file by itself when a session reads or edits a matching file in its
  working folder. The table at the top of the core names, for each kind of work, the rule file to read first when it was
  not loaded. Four of them (`lead-brief.md`, `lead-team.md`, `skills-plugins.md`, `upkeep.md`) are marked "read it" there: they are read
  on demand.
- **`agents/*.md`** go to `~/.claude/agents/`. Each file has a frontmatter block (`name`, `description`, `tools`,
  `model`, `effort`) and a short body with that agent's rules. The files are short on purpose: sub-agents load
  `~/.claude/CLAUDE.md` on their own (see the Claude Code
  [sub-agents documentation](https://code.claude.com/docs/en/sub-agents)), so shared rules such as the Working
  Discipline are written once in the core.
- **`skills/expert-brief/`** goes to `~/.claude/skills/`. One skill with four reference files: how the lead carries out
  the eight steps of `rules/lead-brief.md`. You do not type it: where the guards are on, the session check puts its text into the session at every start, resume and fork of a main session, and again after a compaction (not after /clear), so it
  does not depend on the skill list or on a "read this file" rule.
- **`hooks/*.ps1`** go to `~/.claude/hooks/`. Four guards (three run before a tool call, one at session start) and
  their test files. They run only when `~/.claude/settings.json` names them with their full path.
- **`tools/*.ps1`** go to `~/.claude/tools/`:
  - `lock.ps1`: the one shared lock tool for device locks, build locks and task claims;
  - `copy-home.ps1`: brings a writer's copy home into the main tree in one checked step;
  - `source-snapshot.ps1`: records the app sources before a test-repair task and lists what the task changed;
  - `rules-check.ps1`: the consistency check of the whole setup (and `-ExpectedHooks` prints the hooks block);
  - `rules-inventory.ps1` with `rules-inventory.json`: the numbered inventory of every rule sentence;
  - `backup.ps1`: packages of the setup, and the restore;
  - `env-check.ps1`: reads the machine and prints which tools are installed and how to install the missing ones;
  - `rules-check.tests.ps1` and `rules-files.tests.ps1`: the tests of the check itself.
- **`settings.example.json`** holds an optional `permissions` block (ask before commits, pushes, PRs and releases;
  deny secret files, history-destroying git commands and force pushes) and the `hooks` block that switches the guards
  on, with a made-up path. See [install, step 2](install.md#2-switch-the-guards-on-windows) and
  [Safety settings](safety-and-backup.md#safety-settings).
- **`protected-folders.txt`** goes to `~/.claude/`. One path per line: folders (or single files) the delete guard
  protects in addition to what it finds by itself. The file in this repository holds only comments.
- **`lessons.md`** goes to `~/.claude/`. One line per lesson; the file in this repository is the empty template.

The guards and tools are PowerShell 7 scripts, written for and tested on Windows only.

## The flow of a task

1. **Expert brief** (`rules/lead-brief.md`). For every request, the smallest too, `project-lead` turns your everyday
   words into the brief a top specialist would write, in eight steps: the goal, what you mean, standards by name, the
   level (never the simplest version by default), a choice between two readings, what "done" means, the best tool, and
   one plain line that says it back in your language ("here is how I understood it"). Small work and bug fixes then go
   on at once; a Medium new feature and all Big work wait for your yes to the plan.
2. **Sizing and build order** (`rules/lead-team.md`). Small (a few files): the lead writes it and one reviewer checks.
   One-page product from scratch (a whole new product of one screen, page or file, with no accounts, payments or server
   of ours): one writer, then one review pass and the blind run at the same time. Medium: one writer and one or two
   reviewers; the tests are written while the writer builds, then review and the blind run start together, at most 3
   rounds. Big: research, plan with wireframe, your yes, then writer/reviewer pairs, at most 3 rounds. Only blocker or
   major findings start another round. For a new product or a Medium or Big feature the plan first lists the build
   order: what is stored and who may see it, one thin path that works from end to end, the features each complete, and
   last what spans the whole. What you asked for is kept as numbered promises with tests from outside
   (`rules/features-and-screens.md`).
3. **Research.** Law and licences (`legal-ip-advisor`), security (`security-auditor`), competitors, and a GitHub search
   for open-source projects that solve the problem, reused only under permissive licences.
4. **Plan and wireframe.** `ui-ux-architect` draws it (ASCII, Mermaid or SVG). Medium and Big work is not coded or
   installed before you approve; Small work and bug fixes are done right away. Whatever the size, a service that can
   cost money, free plans included, is connected only after your own yes for it: the lead first tells you the monthly
   estimate, the most you can lose and what stops working at the limit (`rules/paid-services.md`).
5. **Claim, copy, writer and reviewer pairs** (`rules/copies-and-claims.md`). A session claims a task before it
   changes files, so two sessions never do the same work. Work on files the build compiles is done in the writer's
   own copy of the project; when it is finished the lead brings it home with `copy-home.ps1` while holding the build
   lock. Each writer works from the brief and shares a notes file with its reviewer. Two writers never edit the same
   file at once.
6. **Five-layer pre-delivery verification** (`rules/features-and-screens.md`). Real-life rules first, measurable rules
   turned into automatic checks, a critic's self-review of the real result (screenshot, render, numbers), a
   walkthrough as the person who will use it, and going beyond one expert: several experts' eyes, every case instead
   of a sample, every number computed twice, a deliberate attempt to break it. Every real-world rule has an official
   source and a test in the section's rulebook (`docs/rules/<section>.md` in the project).
7. **A second pair of eyes** (`rules/features-and-screens.md`). Before you see anything as ready, an agent that did not
   make it examines the real result, and blocker and major findings are fixed first, in at most 3 rounds. What reaches
   you says who looked, what was found and fixed, what still stands and what nobody checked. When a Medium or Big
   feature or a new one-page product lands, a fresh reviewer who never saw the code also tries the promises (the blind
   run); the delivery report gives the counts, and nothing is reported as done while a promise is red.
8. **Picture before tests, then the finger test.** A visible change is rendered once and shown to you; only after your OK
   do long device tests and the full suite run. When the device tests of a mobile app are green, its main actions are
   repeated on an emulator through the system's own touch path, one at a time at a person's pace, each followed by a
   screenshot that is checked; on your own phone only the lead does this, after the install and only when the phone lets
   the PC send touches (`rules/android-ios.md`).
9. **No regressions, independent review, install, then git** (`CLAUDE.md` section 6). Before every install on your
   device an automated whole-app tour runs on an emulator and each screen is compared with its last approved picture;
   every task in the build has had one reviewer pass by an agent that did not write it. Then the lead (never a
   sub-agent) installs on the test device, preserving app data; then a `git status` and diff summary. A commit happens
   only after your approval, or under a standing approval you gave yourself and that is recorded in the project's own
   `CLAUDE.md`. Push and store uploads always need a fresh yes.

## The fast lane for small visible changes

A change to what is shown only (a text, a colour, an icon, spacing, hiding or removing an element) that touches no
stored data, logic, permission, network, account or payment is made by the lead in minutes: the edit, a compile, the
touched tests, one short look by a second agent at the picture and the diff, then one picture to you. It
is not installed on your device by itself. The lead lists it as waiting and tells you in one plain line how many changes wait for the phone. The heavy steps (one independent review of the
combined diff, the full suite, the whole-app tour, one install, the commit) run once for all waiting changes together:
at the end of the working day, when you ask for the install, and before bigger work is installed. A change that turns
out to touch more than what is shown leaves the fast lane and is sized again.

## Rule files and the rule inventory

The single rules file grew until every session paid for all of it. It was split: the core keeps what everyone needs
every time, and twelve rule files hold the rest (`lead-brief.md` is the newest). The risk of a
split is that a rule gets lost, doubled or quietly changed on the way. The inventory answers that risk:

- `tools/rules-inventory.json` has one numbered entry for every sentence, table row, heading and `paths:` list of the
  core and the rule files, with the file it stands in and the line it stands under.
- `rules-inventory.ps1` (run by `rules-check.ps1`, which the session check runs at every session start) fails when a
  sentence is in no file any more, stands twice, stands in another place, or has no entry.
- A change made on purpose is recorded with a reason: `-Reword <id>`, `-Retire <id>`, `-Move`, or `-Add` for a new
  rule. `-Changes` lists every recorded change.
- The pin: `rules-check.ps1` holds one line with the number of entries and a digest of all of them. After any recorded
  change the check fails until that line is replaced by the one `-Pin` prints. That second step is what makes a change
  seen; an entry edited by hand breaks the pin as well.

This is also why the lead, after the first meeting (it introduces itself, asks your name and fills in the Owner Profile
of your own copy), records the changed profile lines and pins them.

## The four guards

A guard is a hook: a script Claude Code runs before a tool call (or at session start), which can refuse the call.

- **`guard.ps1`** (device and build guard, for the `Bash` and `PowerShell` tools). It denies an `adb` command that
  names no device (it would reach whichever device is connected, including your own phone), a Gradle task that
  installs to or runs on every connected device, a device it cannot read from the command, and a Gradle command that
  builds, lints, tests, cleans or installs outside the build lock (it must stand inside the `-Command` of
  `lock.ps1 -Run ... -Name <project>-build`). For a sub-agent it also denies anything but reading on a physical device
  and stopping every build daemon on the machine. Not seen: commands hidden in script files, `python -c`, `flutter`,
  `react-native`, `fastboot`, an encoded PowerShell command, a build started from a script file, other build tools,
  commands that mention none of the words it watches for (`adb`, `gradle`; for a sub-agent also the words that stop
  processes), and a command longer than 200,000 characters. A side session is a main session to it.
- **`agent-guard.ps1`** (roster guard, for the `Agent` tool). It denies a launch whose type is not one of the agent
  files in `~/.claude/agents`: a generic agent, a plugin's agent, a launch that names no type, a fork of the session.
  The app's own utilities without a roster equivalent pass. Not seen: agents started by a workflow script or by a
  skill that runs in its own agent.
- **`delete-guard.ps1`** (delete guard, for `Bash` and `PowerShell`). It denies a delete command (`rm`, `Remove-Item`
  and its short names, `rd`, `del`, `git rm`, `find ... -delete`, `xargs rm` and more) whose target is, as a whole, a
  drive, your user folder or one of its own folders, the Claude setup, the backup folder, a folder or file listed in
  `~/.claude/protected-folders.txt`, a project root or its `.git` folder, or a folder that holds a project. Free: a
  single file, a folder inside a project (build output, a module), a narrower pattern, anything under the temp folder.
  Not seen: targets read from a file or made by another program, a script file that deletes, a move, code in another
  language that does not name its folder literally, many files deleted one by one. It remembers the projects sessions
  work in (`~/.claude/known-projects.txt`, written by the guard itself).
- **`session-check.ps1`** (at session start, resume and fork, and after a compaction; not after /clear). It runs `rules-check.ps1`, reads what the last backup
  run left behind, and starts `backup.ps1 -MakeIfDue` in the background. It also puts the text of the
  `expert-brief` skill into the session at every start, resume and fork of a main session, and again after a compaction
  (not after /clear), which costs a few hundred words of context; after a compaction only the method is handed over, the
  checks do not run again. Apart from that it hands the
  session a short note only when something is off; it never holds a session up and stops nothing.

Failure behaviour: the three guards that run before a tool call are registered with `"onFailure": "block"`, so a guard
that cannot start, ends with an error code or is cut off at its 30-second limit stops the call (Claude Code v2.1.295
or later; see the [hooks reference](https://code.claude.com/docs/en/hooks)). A guard that runs but cannot read a call
gives no decision. The device guard and the delete guard are each started once for every Bash or PowerShell command,
without a filter (`if`), and end without a decision when the command holds none of the words they watch for; that is
two short process starts per command and never more. (In 1.3.0 each was registered through dozens of filtered
handlers; a filter is best-effort, and a command that Claude Code could not split, a long one for example, could start
every handler of its tool at once.)
`rules-check.ps1` compares your `settings.json` with the table
of registrations it holds, and `-ExpectedHooks` prints that table as the block to paste. A guard is a backstop, not
the rule: what it misses is still forbidden.

## Locks, claims and copies

`tools/lock.ps1` is the one lock tool (`rules/builds-and-locks.md`). A lock is a file in the project's shared lock
folder (named in the project's own `CLAUDE.md`): a device lock is named by the exact adb serial, the build lock
`<project>-build`, a task claim `task-<name>`. The preferred form takes the lock, runs the job and releases it in one
step; a busy lock is waited for inside that one command; at the time limit the job and everything it started is
stopped; only the token that took a lock releases it; only the lead clears a stale lock, after confirming its holder
stopped. Never write a lock script of your own: the tool's header lists what it guarantees and how to call it.

## Safety rules that apply everywhere

No agent deletes anything on its own: it lists what it wants to remove and `project-lead` decides, telling you in one
plain line what goes away from the screen and why (every removal stays recoverable from git; your own stored data is
never deleted without your explicit yes). No secrets in code, no reading `.env`, no commit or push without approval,
no e-mail before you saw the exact text, licences that allow paid commercial use only, no made-up pictures of real
places, no estimated prices. Key exchanges that protect user data use hybrid post-quantum encryption (X25519 +
ML-KEM-768), and the data itself AES-256-GCM or ChaCha20-Poly1305 (`rules/encryption.md`). Where an app, page or game
reaches a database directly, the database's own access rules deny by default and a kept test proves them.

## Plain words

Questions and reports to you describe what you would see or lose (a screen, a button, a message, your data), why, and
Claude's recommendation, without code or file names. Technical choices are Claude's to make. If you read code, change
that rule in `CLAUDE.md` section 1 (and record the change in the rule inventory).

## Working Discipline

Every agent follows the same block in `CLAUDE.md` section 4: better the brief, fix what you find on the way, time
limits and honest status, stay in scope with no side effects, consistency, know your limits, sources first with no
guessing, no bad work, no slowness and no wasted quota (read only what is needed, reuse the agent that has the context,
run only the touched tests, wait inside one command, parallel work, briefs that carry the evidence), independent
review before anything public, and reviewers who judge the real result. App memory and build memory are in
`rules/builds-and-locks.md`, agent memory in `rules/lead-team.md`.

## Certainty gate

An agent reports something as done only with evidence for each claim: the command it ran and its result. Weak spots
found in real agents' work are checked before every report: warnings (proven by a non-quiet build that really
recompiled, plus lint), user data (every storage path tried against a damaged file, a newer format, restoring twice,
restoring on a new phone after deletions and a crash mid-write), real use (hardware and background features run the
way a user runs them; motion nobody watched is "not watched"), the owner's words (built as meant in daily life, naming
the reading chosen when there are two) and generated content (a separate native-level review). The device items are
in `rules/android-ios.md`: device tests (a test that never ran is "not run", never "passing"), crashes (crash records
read after every install on a real device plus a scripted stress pass; any crash blocks "done"), the finger test, a real renderer, and shared machines (locks,
installs only to the locked device by serial). Related delivery rules: build what was approved, user data survives
every exit (`rules/features-and-screens.md`), a red test never rolls the app back (`rules/builds-and-locks.md`), and
delivery paths such as reminders and alarms checked where they are set (`rules/android-ios.md`).

## Security as a red team

`security-auditor` is a writer, not only a reviewer: it attacks the project's own app and services (on an emulator, a
local or test backend, your own cloud project; never third-party systems, production user data or your phone), proves
each weakness with a reproducible attack, fixes the root cause, keeps the attack as a regression test and re-runs it.
Every fix it writes gets an independent `code-reviewer` pass through `project-lead` before it ships.

## Skills and plugins

Skills and plugins are methods; `CLAUDE.md` is the law. `rules/skills-plugins.md` is the compatibility map: a skill
step that would dispatch a generic agent uses the matching roster agent instead; any step that commits, pushes or
opens a PR stops at your approval gate; "delete the code" steps set the code aside instead; skills that send code or
data to outside services run only after your yes. The roster stays at 26 agents.

## Devices

One agent at a time uses a shared test device (a lock per device), and one agent at a time builds the same project
tree (the build lock), so parallel agents never crash each other's builds. Device tests run on an emulator by default.
Only the lead installs on your own device, a complete and reviewed build, after a backup of the app's data. Where a
project's `CLAUDE.md` and the global one differ, the stricter rule wins.

## Lessons Loop

When an agent's mistake comes to light, `project-lead` repairs it, adds the narrowest rule or automatic guard that
prevents it (in the core only when everyone needs it every time, otherwise in the matching rule file or agent file),
records the change in the rule inventory, and writes one line in `~/.claude/lessons.md` (see `lessons.md` in the
repository for the format).

## Backup and restore

`tools/backup.ps1` makes one-file packages of the setup in `Documents\Claude-Backup` and puts one back with
`-Restore`. The session check refreshes the package when something changed. The package leaves out the login,
transcripts and secret stores, and replaces secret values in the settings by a marker as far as a tool can tell; it is
a plain zip, not encrypted, so it does not belong in a cloud folder.
[Backup: what happens by itself](safety-and-backup.md#backup-what-happens-by-itself) and the tool's header say what it
cannot promise.

## Models and effort

Set per agent in its frontmatter, explicitly (only `project-lead` inherits the session's model), and written once
more in the tiering rule of `rules/lead-team.md`; the rules check compares the two. Defaults: `fable` only for
`security-auditor`; `opus` for code that ships, `code-reviewer`, `devops-engineer` and the designers
(`ui-ux-architect`, `visual-designer`); `sonnet` for tests, assets, copy, docs, QA, performance, store, market, the git
gate, `legal-ip-advisor` and the other bench writers. Effort is `xhigh` for `legal-ip-advisor` and `test-engineer`;
`high` for every `fable` and `opus` agent and for `qa-accessibility-lead`, `mobile-store-specialist` and
`data-analyst`; `medium` for the rest. The lead lowers a tier only for mechanical work a tool proves, or for a legal or
security pass over a change that touches no personal data, licence, payment, account, network or storage, and raises it
for what is costly when wrong, legal decisions included. The `code-reviewer` pass never runs on a weaker model than the
agent that wrote the change, except for mechanical work a tool proves. The roster is 1 lead, 11 core writers, 9 core reviewers
and 5 bench writers.

## Settings watch

At the start of a session, and whenever a tool is denied or missing, Claude checks your Claude Code settings and tells
you in one line what is off and why it matters. It never changes permission modes, sandbox or trust settings itself; it
names the exact place where you change them. No agent switches a guard off or edits a guard or its registration.
