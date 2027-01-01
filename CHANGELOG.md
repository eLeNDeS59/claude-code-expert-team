# Changelog

## 1.6.0 - 2027-01-01

- **A build order before the first file** (`rules/lead-team.md`): for a new product and for every Medium or Big feature,
  the plan lists its steps in the order they are built and says why: first what is stored, who owns it and who may see
  it; then one thin path that works from end to end on the real kind of target (a step on the way, never a delivery);
  then the features, each complete with its empty, loading, offline and error states and tested and reviewed before
  anything is built on it; last, what spans the whole.
- **"Nobody told me" is never an answer** (`rules/lead-brief.md`): what a specialist of the field knows is the lead's to
  find, not yours to mention. Of what a specialist needs, you are asked only for facts you alone know. When something a specialist would have known comes to
  light later, the lead names what it missed, repairs it and records it.
- **Every row has an owner** (`rules/encryption.md`): where an app, a page or a game reaches a database, file storage or
  a live channel without a server of your own in between, the provider's own access rules decide who reads and writes
  what, never the app's code. They are written in the file that creates the table or bucket, deny by default, and are
  proved by a kept test as the owner of the data, another signed-in user, a guest and nobody. The rule file now also
  loads by itself on SQL, migration and access-rules files, and the core's table names a database. Where the platform the
  product lives in sets the rules itself and gives no second account, the report says that no second person tried it.
- **The promise list and the blind run** (`rules/features-and-screens.md`): the yes-or-no checks of each request that
  say what a user can do, see or get are kept as numbered promises, and each gets a test from outside the product (one
  that no machine can judge or reach is marked "by hand", with the reason and who tries it). A
  fresh reviewer who never saw the code tries them when a Medium or Big feature or a new one-page product lands. A
  failure comes with its evidence, nothing is reported as done while a promise is red, and every delivery report gives
  the counts.
- **A lighter size for a one-page product** (`rules/lead-team.md`): a whole new product of one screen, page or file that
  does one job, with no accounts, payments or server of ours, gets one writer, and then one review pass and the blind
  run at the same time (a security review too where the rules name one). In a Medium feature the tests are now written
  while the writer builds, and review and the blind run then start together.
- **A feature of a plan you already pay for** (`rules/paid-services.md`) needs no new yes, only one plain line, when the
  provider's page says it is included and that use beyond the allowance stops or is not charged, and your picture of the
  plan shows extra usage off. Otherwise it waits for your yes like a new service.
- **What a page in a browser may keep** (`rules/encryption.md`): only what must survive a reload, and the page tells its
  user so; never a password, card data or a secret key. It is not encrypted there by default: a browser has no keystore, and the security review decides case by case.
- **New skill `expert-brief`** (`skills/expert-brief/`): the lead's working method for carrying out the eight steps,
  with a seven-part brief for an agent, the lead's check of its own work before anyone else looks, a table for when a
  result surprises, and a source map. You do not type it: where the guards are on, the session check
  puts its text into the session at every start, resume and fork of a main session, and again after a compaction (not
  after /clear). It copies no course text and names its sources (the AI Fluency
  Framework by Rick Dakan and Joseph Feller, courses of Claude Academy and Anthropic's prompting guide) as links only.
- **The session check hands over the skill** (`hooks/session-check.ps1`): a fourth step, with five new checks in its
  tests (21 in all). It hands the skill over at every start, resume and fork of a main session, and again after a
  compaction (not after /clear); its registration now also covers a compaction (`settings.example.json`,
  `tools/rules-check.ps1`), and after one only the method is handed over, the checks do not run again. Measured first: with many plugins installed the skill list drops a little-used skill's description,
  and a rule that only says "read this file" was not followed in small jobs.
- **Around them:** eight agent files changed to match (`project-lead`, `code-reviewer`, `test-engineer`,
  `qa-accessibility-lead`, `security-auditor`, `ui-ux-architect`, `devops-engineer`, `game-developer`). Section 7
  of the core (`CLAUDE.md`) names the session check's new step. The rule
  inventory now has 620 numbered entries, 617 of them live (3 are retired). The team is still 26 agents, with 12 rule
  files and four guards.
  **When you update from 1.5.0:** back up `~/.claude`, extract the new package over it (the new `skills/expert-brief`
  folder comes with it), on Windows take the download mark off the scripts again
  (`Get-ChildItem "$HOME\.claude\hooks","$HOME\.claude\tools" -Filter *.ps1 | Unblock-File`; without this the guards
  cannot start and Claude's commands are refused), then run the rules check. It will name the session check, because
  its registration changed: print the block with `pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1" -ExpectedHooks`,
  put what it prints in place of the `"hooks"` block of your `~/.claude/settings.json` (keep other hooks of your own
  next to it; [install, step 2](docs/install.md#2-switch-the-guards-on-windows)), run the rules check again, then start a
  new session; rules count only in sessions started after the change. As with any update, keep your own `lessons.md` and `protected-folders.txt` from the
  backup; the lead asks for your Owner Profile again.
- **How it was tried.** The rules 1.6.0 started with were tried once in a live job, a one-page product that a fresh
  session built from one plain sentence: the build order, "nobody told me", the promise list and the blind run. "Every
  row has an owner" was tried only in part: the platform the page lives in sets its own access rules, so none were
  written, and there was no second account to test them with. The blind run found two blocking flaws while all 74 tests
  were green, and later a third one that a fix had brought in. That trial also showed the cost: about three hours, five
  agents and about 1.3 million tokens for one page, and a first delivery that needed three review rounds; the fixes
  after the third round were checked by tests only. Written because of that trial and not tried in a live job yet: the
  lighter size for a one-page product, the new order of tests, review and blind run in Medium work, the sentences on a
  plan you already pay for, on a page in a browser and on a platform that sets its own access rules, and the
  `expert-brief` skill.
  In a first measurement with three fresh sessions the lead did not load the skill by itself, nor after a rule
  told it to read the skill's file. The session check now puts the text into every main session, and in one fresh
  session it was there from the start. Whether the lead then follows it in the later steps of a job is not yet measured.

## 1.5.0 - 2026-12-27

- **Understood like a specialist.** New rule file `rules/lead-brief.md` (the 12th): for every request, the smallest
  too, of every kind (an app, a site, a game, a text, a picture, a video, data), the lead settles eight steps before
  anything is made or changed. (1) The goal behind your words. (2) It opens the thing you mean and looks at it as you
  see it; a complaint about a fault or about speed is reproduced or measured first, and one that cannot be is reported
  as probably fixed, never as fixed. (3) It names the work as a specialist would and checks what a specialist checks
  untold; what is more than the request is offered, not built. (4) The level: never the simplest version by default,
  honest about where this PC, the tools or the time fall short, and asked first when your words leave it open and
  the levels differ much in time or cost.
  (5) Where two readings are possible it chooses the everyday one and names it; it asks only when nothing makes one
  likelier or a wrong guess would be costly (one question, numbered choices, its recommendation first). Facts only you
  know are never made up, and a matter of taste gets two or three drafts instead of a question. (6) "Done" is written
  as yes-or-no checks, at least one that you can make yourself without code. (7) The best means, not the first: where
  the project has no tool for the job yet, at least two are compared; what is weak or missing is added from official
  sources within the standing approval (for a Medium or Big new feature only after your yes to the plan), and a tool
  that needs your login, payment, licence or a security change, sends project data
  outside or can cost money is recommended in one line and waits for your yes. (8) It says it all back in one plain
  line per wish, in your language, before the work and never only in the final report. Small work and bug fixes then
  go on at once (you can stop them); a Medium new feature and all Big work wait for your yes to the plan.
- **A misreading is the team's mistake.** When you have to say "I did not mean that", the lead tells you in one plain
  line what it had understood, repairs it and records which step was skipped or too weak. After a second miss on one
  request nothing more is built until you have said yes to an example.
- **The lead's own ideas** (`rules/lead-brief.md`): once the lead understands a project, whenever it sees a feature
  missing that nobody asked for, and only then, it offers at most three numbered ideas, the most useful first, each
  with what you would gain, what a user runs into without it, roughly how long until you can try it and, if there is
  any, the cost, the data that would leave the device or what the law would ask. It names the one it would start with;
  "1 and 3", "all" or "none" is a full answer. Nothing is built before you pick it, at most one list comes on a
  working day, it never holds up the work you asked for, and every offer is kept in the project's open-work file so
  that no idea is offered again unless you ask or the reason you passed it over is gone. A bug, a security or data-loss hole in what is already built, and what the asked work
  needs to be complete are not ideas: they are done without asking.
- **Around them:** the core's Section 3 step 1 is now a short pointer to the new file (its list of what a brief covers
  moved into steps 3 and 6 there), the core's table has a row for it, and "Top Tier" says that a missing feature is not
  built but offered by the lead. The Five-Layer self-review (`rules/features-and-screens.md`) no longer adds "up to 3
  improvement ideas" to every delivery; ideas now come only by the rule above. `rules/skills-plugins.md` says plainly
  that Small work skips the planning skills and the approval gate, never the eight steps. `agents/project-lead.md`
  points to the new file. The rule inventory now has 573 numbered entries, 570 of them live (3 are retired).
  **When you update:** copy `rules/lead-brief.md` into `~/.claude/rules/` together with the changed files, then start
  a new session; rules count only in sessions started after the change.
- **Not tried in a live project yet.** Both rules were reviewed in three rounds by agents that did not write them
  (consistency, the owner's seat, a stress test of the steps); nobody has used them in a real project so far.

## 1.4.0 - 2026-12-26

- **First meeting.** The published `CLAUDE.md` holds nobody's name. While the Owner Profile still holds a `{{...}}`
  value, the lead introduces itself at the first session, asks your name and the few things it cannot see for itself
  (country, test devices, image and video tool), takes the language from your messages, the time zone from the PC's
  clock and the legal modules from the country, writes them into the profile of your own copy, records the changed
  lines in the rule inventory and pins them. New line at the top of the core (it replaces "Start Here") and a new
  "First Meeting" rule in `rules/upkeep.md`: it asks once per session and never holds up the work, a value you do
  not want to give becomes `not given`, and the profile is never copied into a repository, a public page or a brief
  for an outside service (it stands in your `CLAUDE.md`, the rule inventory and your local backup package). Quick
  start step 3 is now "Meet the lead".
- **No surprise bill.** New eleventh rule file `rules/paid-services.md`: before a service that can cost money is
  connected, free plans included, the lead reads the provider's own page that day, tells you the monthly estimate, the
  most you can lose and what stops working at the limit, and waits for your yes. A budget that only sends an alert is
  never called a limit, only you enter payment details, and tests and agents never spend.
- **A second pair of eyes before the owner sees anything** (`rules/features-and-screens.md`): nothing is put before you
  as ready until a roster agent that did not make it has examined the real result, in the fast lane too (one short
  look). What reaches you says who looked, what was found and fixed, and what nobody checked. Only what you ask to see
  at once comes unreviewed, labelled "not reviewed yet".
- **Green is never bought by removing what the app does** (`rules/builds-and-locks.md`): an error, a warning or a red
  test is repaired at its cause, never by deleting, emptying, skipping or switching off what it sits in. When there is
  no other way, the agent stops and the lead decides and tells you what would go away. A fix is reported with what the
  removed lines did and the test counts before and after; the Certainty gate in the core asks for the same.
- **Honest verdict, no empty praise** (`CLAUDE.md` section 1): before starting on your idea, the lead learns why you want
  it and says whether it is good, middling or poor and why, its biggest risk, and a better way if there is one. If you
  insist, it does it without arguing again.
- **Phones, tablets and foldables alike** (`rules/android-ios.md`): every mobile app, game or book is built for all of
  them from its first sketch, with a layout made for a wide window, and keeps your place when the device is folded,
  unfolded, turned or resized. The file's `paths:` list now also names Godot and Unity project files, so it loads for
  games too.
- **Finger test** (`rules/android-ios.md`): after the device tests are green, the main actions of the touched screens are
  repeated through the system's own touch path, one at a time at a person's pace, each followed by a checked screenshot.
  On your own phone only the lead runs it, and only when the phone lets the PC send touches; otherwise the report says
  it was not run.
- **Three review rounds** instead of two (`CLAUDE.md` section 4, `rules/lead-team.md`): what still stands after them is
  told to you plainly and never shown as done.
- **Agents:** `legal-ip-advisor` moves from `fable` to `sonnet` at effort `xhigh`, and `test-engineer` now runs at
  `xhigh`; only `security-auditor` is left on `fable`. The tiering rule in `rules/lead-team.md` says the same.
- **Guards: one handler each, no filter.** `guard.ps1` and `delete-guard.ps1` were registered through 66 handlers, each
  with one `"if"` filter. A filter is best-effort: when Claude Code cannot split a command into subcommands it starts
  the hook without applying it, so a long command could start every filtered handler of its tool at once, and on a PC
  busy with builds none of them answered within its time limit; harmless commands were blocked again and again. Each
  guard is now registered through one handler without a filter: two short starts for every command, never more
  (measured on a busy PC: 0.6 to 1.9 seconds for both), and each ends without a decision when the command does not
  concern it. Both were proven live (each refused its own forbidden command in Bash and in PowerShell).
  **When you update:** take the old handlers of these two guards out of `"hooks"` in your `settings.json` and put in
  what `rules-check.ps1 -ExpectedHooks` prints; the rules check now refuses old filtered handlers left next to the new
  one. `settings.example.json` holds the new block.
- **Two thirds of the machine's memory** (`rules/builds-and-locks.md`): the builds, daemons, emulators and test runs of
  all sessions together take at most two thirds of the installed memory, computed from the measured total; a job that
  would pass it waits.
- **The rules checker reads every effort level** the tiering line names (`xhigh` too), with tests.
- **Front page redesigned** (English and Turkish), with a banner (`docs/assets/banner.svg`). The long sections moved into
  `docs/`, each page in both languages: `features`, `install`, `safety-and-backup`, `guards`, `team` and `faq`.
  `docs/how-it-works` and `docs/customize` were brought up to this version.

## 1.3.0 - 2026-12-23

- **Core and rule files.** `CLAUDE.md` is now a short core (what every session and every sub-agent needs every time,
  held under a checked limit of 26,000 characters) and the rest lives in ten rule files in `rules/`, each with a
  `paths:` list so that it loads only where it applies: `android-ios`, `web-php`, `builds-and-locks`,
  `copies-and-claims`, `features-and-screens`, `legal-licences`, `encryption`, `lead-team`, `skills-plugins`,
  `upkeep`. A table at the top of the core names the rule file to read before each kind of work. The Owner Profile is
  now a section of the core (the old "START HERE" comment is gone).
- **Rule inventory.** `tools/rules-inventory.ps1` with `tools/rules-inventory.json`: one numbered entry per sentence,
  table row, heading and `paths:` list of the core and the rule files. A sentence that is lost, doubled, moved or
  changed without a record fails the rules check; a change made on purpose is recorded with a reason and then pinned
  in `rules-check.ps1`. Filling in the Owner Profile is recorded once (README, quick start, step 3).
- **Four guards** in `hooks/`, each with its tests, switched on by the `hooks` block of `settings.json`:
  - `guard.ps1`: an `adb` command must name its device; no Gradle task installs to or runs on every connected device;
    a Gradle build, lint, test, clean or install runs only inside the build lock (**the build-lock check**); a
    sub-agent never writes to a physical device and never stops every build daemon on the machine.
  - `agent-guard.ps1`: only the 26 roster agents start (no generic agent, plugin agent, untyped launch or fork).
  - `delete-guard.ps1`: no command deletes, as a whole, a drive, the user folder or one of its own folders, the Claude
    setup, the backup folder, a folder listed in `protected-folders.txt`, a project folder or a folder that holds one.
  - `session-check.ps1`: at session start it runs the rules check, reads the last backup run's report and refreshes
    the backup; it speaks only when something is off.
  Each guard's header lists what it does not see; the README repeats it in one table. A guard is a backstop, not the
  rule.
- **`onFailure: "block"` and a 30-second limit.** The three guards that run before a tool call are registered with
  `"onFailure": "block"`, so a guard that cannot start, ends with an error code or is cut off stops the call instead of
  letting it through (Claude Code v2.1.295 or later). Every guard handler carries `"timeout": 30`.
  `rules-check.ps1 -ExpectedHooks` prints the exact block for your own folder.
- **Tools** in `tools/`: `lock.ps1` (the one shared lock tool for device locks, build locks and task claims: atomic,
  waits inside one command, time limit, only the taking token releases), `copy-home.ps1` (brings a writer's copy home
  into the main tree in one checked step), `backup.ps1` (one-file packages of the setup with secret values taken out
  as far as a tool can tell, and the restore; the package is a plain zip, not encrypted), `source-snapshot.ps1`,
  `rules-check.ps1` (the consistency check of core, rule files, agents, tools, guards and settings) with its tests,
  and `env-check.ps1`. The guards and tools are PowerShell 7 scripts, written for and tested on Windows only.
- **Fast lane for small visible changes** (`rules/lead-team.md`): a change to what is shown only is made in minutes
  and shown as a picture; the independent review, the full suite, the whole-app tour, the install and the commit run
  once for all waiting changes together.
- **New and changed rules:** one main session manages (side sessions report to it); task claims and writers in their
  own copy; an independent review before every install (finish order 2b); a standing approval for local commits
  counts only when the owner gave it and the project's own `CLAUDE.md` records it, and never covers a push or a
  release; "Automatic guards" in section 7.
- **Agents:** every agent now names its model and effort explicitly (only `project-lead` inherits): `fable` for
  `security-auditor` and `legal-ip-advisor`, `opus` for shipping code, its review, release engineering and design,
  `sonnet` for the rest; the rules check compares the frontmatter with the tiering rule. `code-reviewer` was rewritten
  (bugs and data-loss paths first). Agent files point to the lock tool and the rule files instead of repeating them.
- `settings.example.json`: the permission rules are unchanged (98 ask, 103 deny); the `hooks` block was added, with a
  made-up path. New example `protected-folders.txt` (comments only). `.gitattributes` keeps the files with LF line
  endings on every machine, as they are tested.
- README, README.tr, `docs/how-it-works` and `docs/customize` (English and Turkish) rewritten for the new layout: the
  four guards and what they do not see, the quick start with the hooks block and the profile step, the backup that
  runs by itself, the rule inventory. New notes: not affiliated with Anthropic, the scripts fall under the same licence,
  a fuller "not legal advice" and as-is sentence.
- **Upgrading from 1.2.0:** back up `~/.claude` first. This version replaces `CLAUDE.md` and the agents, and adds
  `rules/`, `hooks/` and more tools; keep your own `lessons.md` and fill in the Owner Profile again.

## 1.2.0 - 2026-12-06

- `CLAUDE.md` section 1: new **Plain Words, No Code** rule (questions and reports describe what the owner sees or
  loses, never code or file names; delete it if you read code).
- `CLAUDE.md` section 2: **Deletions Decided by the Lead** replaces the blanket approval rule (agents list, the lead
  decides, the owner gets one plain line, every removal stays recoverable from git, the owner's stored data is never
  deleted without an explicit yes; the stricter wording is kept as an alternative). New **Post-Quantum Encryption by
  Default** (hybrid ML-KEM X25519 + ML-KEM-768 for key exchange, AES-256-GCM or ChaCha20-Poly1305 for data, platform
  keystore for on-device data, vetted libraries only, migration tested on a copy).
- `CLAUDE.md` section 4: new **Installed Skills & Plugins compatibility map** (skills are methods, the file is the
  law: roster agents replace generic ones, git steps stop at the approval gate, TDD "delete" means set aside, outside
  services only after a yes, hooks never weakened, learned patterns only become rules through the Lessons Loop).
- `CLAUDE.md` section 4: roster counts now 1 lead, 11 core writers, 9 core reviewers, 5 bench writers.
  `security-auditor` is a writer and a red team on the `fable` model tier, and its fixes get an independent
  `code-reviewer` pass; `ui-ux-architect` and `visual-designer` moved to the inherited model.
- `CLAUDE.md` section 4: stricter **locks** (shared lock folder named in the project's `CLAUDE.md`, device locks named
  by the exact serial, atomic creation, delete only your own lock, never wipe an emulator you did not start, only the
  lead installs on the owner's own phone and only a complete current build, builds stay compiling).
- `CLAUDE.md` Working Discipline: new **App memory decided by Claude**, **No bad work, no slowness, no wasted quota**
  (reading, reuse, testing, waiting, parallel work, briefs and rounds, **agent memory**, measuring) and the
  **Certainty gate** (evidence per claim; device tests, warnings, user data, real use, the owner's words, generated
  content, crashes, shared machines).
- `CLAUDE.md` section 5: new **Top Tier, Every Time**, **Delivery paths checked where they are set**, **User data
  survives every exit** and **A red test never rolls the app back**.
- `CLAUDE.md` section 6: new **Build what was approved**, **Real use on the real device** and **No regressions**
  (whole-app tour before every install); finish order updated.
- `CLAUDE.md` section 7: the settings watch now also says plugin hooks are never disabled, bypassed or weakened.
- All 26 agents: a "Before you report" line (apply the Working Discipline and the five-layer verification to your own
  result; say what you checked and what you could not). `security-auditor` gains Edit/Write, the red-team brief and a
  post-quantum check.
- README, README.tr, `docs/how-it-works` and `docs/customize` (English and Turkish) updated: model tiers, certainty
  gate, red-team agent, personal-preference rules.
- `settings.example.json` unchanged (the permission set already covers the safety patterns in use).

## 1.1.2 - 2026-11-29

- `CLAUDE.md` restructured into 7 sections: identity and communication; guardrails, security, legal and licences;
  execution workflow; multi-agent orchestration with sizing and concurrency locks; engineering and design standards;
  pre-delivery verification, rulebook and release pipeline; environment check and Claude Code settings watch. The
  Owner profile and the example legal module are kept.
- `CLAUDE.md`: new **Working Discipline** block that every agent follows (better the brief, fix what you find on the
  way, time limits and honest status, stay in scope, consistency, know your limits, sources first, build memory sized
  to the project, independent review before anything public, reviewers judge the real result).
- `CLAUDE.md`: **Five-Layer Pre-Delivery Verification**, the mandatory **Rulebook** (`docs/rules/<section>.md`),
  shared device and build locks with a stale-lock rule, and the Claude Code settings watch.
- All 26 agents shortened: sub-agents load `CLAUDE.md` themselves (see the Claude Code sub-agents documentation), so
  shared rules live there once and each agent file keeps only its role's rules; reports go to the owner's language.
- Agent tool changes: `project-lead` now has Edit/Write, web search, WebFetch and the context7 tools; `docs-writer` and `localization-ux-writer` lost
  the context7 tools (and `docs-writer` the shell); `competitor-analyst` and `growth-aso-seo` lost the context7 tools;
  several agents (`ai-ml-engineer`, `security-auditor`, `legal-ip-advisor`, `mobile-store-specialist`,
  `growth-aso-seo`, `video-producer`, `game-developer`) gained WebSearch; `android-developer` now covers native
  Android and Kotlin Multiplatform only (iOS stays with `ios-developer`).
- New `settings.example.json`: an optional `permissions` block (ask before commits, pushes, PRs and releases; deny
  secret files incl. SSH, git, npm and AWS credentials, history-destroying git commands, force pushes and
  `gh auth token`), with a "Safety settings" section in the README that says plainly it is not a hard security
  boundary (use Claude Code's sandbox for that).
- `CLAUDE.md`: new **Lessons Loop** (repair, narrowest rule, automatic guard, one line in `~/.claude/lessons.md`) and
  an empty `lessons.md` template in the repository root.
- `CLAUDE.md`: device tests run on an emulator by default, on the owner's own device only when the project's
  `CLAUDE.md` says so and after a data backup; installs go only to the locked device by name (`adb -s` /
  `ANDROID_SERIAL`), never to every connected device; the stricter rule wins over a project's `CLAUDE.md`; the settings
  watch never prints secret values; examples made more general.
- README, README.tr, `docs/how-it-works` and `docs/customize` (English and Turkish) updated to the new structure.

## 1.1.1 - 2026-11-28

- Examples in `CLAUDE.md`, the agents and the docs are now general (totals, reminders, forms, sign-up, a mistake
  undone) instead of examples taken from one project.

## 1.1.0 - 2026-11-28

- `CLAUDE.md`: "Find the flaws before the owner does" gains step 4 (live it like the person who will use it: a
  cognitive walkthrough) and step 5 (go beyond what one expert can do: several experts' eyes, every case instead of a
  sample, every number computed twice, red team, one step further).
- `CLAUDE.md`: every real-world rule has an official source and a test, kept in a per-section rulebook
  (`docs/rules/<section>.md`); yearly values are re-checked every 1 January.
- `CLAUDE.md`: shared build lock, so agents building the same project tree take turns.
- All 26 agents: the quality rule now carries the walkthrough, beyond-one-expert and rulebook steps, plus a shared
  build and device lock rule.
- One-download zip (`claude-code-expert-team.zip`) on every release, with `INSTALL.txt` in English and Turkish.
- Turkish versions of `docs/how-it-works` and `docs/customize`; every page links to its other language.

## 1.0.0 - 2026-11-28

First public release.

- Global `CLAUDE.md` template with an Owner profile (placeholders) and an example legal module (Türkiye + EU).
- 26 agent definitions in `agents/`: lead, 10 core writers, 10 core reviewers, 5 bench writers.
- `tools/env-check.ps1`: read-only environment check with official install commands.
- English and Turkish README, `docs/how-it-works.md`, `docs/customize.md`, `CONTRIBUTING.md` (published as-is).
- Licence: CC BY-ND 4.0.
