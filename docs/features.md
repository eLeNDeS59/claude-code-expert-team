# Everything in the box

English | [Türkçe](features.tr.md)

[Back to the front page](../README.md)

**Turn plain requests into expert-quality work: a constitution, a team of 26 agents and four automatic guards for Claude
Code.**

This repository holds one global `CLAUDE.md` (the core rules Claude follows in every project), 12 rule files that
load only where they apply (`rules/`), 26 sub-agent definitions (`agents/`), four guard scripts with their tests
(`hooks/`), the tools the rules name (`tools/`: a shared lock, a rules check with a rule inventory, a backup, an
environment check and two helpers) and one skill for the lead (`skills/expert-brief/`).

## Why it exists

You should not need to know a field's vocabulary to get an expert's result. You say "make this screen nicer" or "I
need the privacy text"; the lead agent turns that into the brief a top specialist would write (standards by name,
acceptance criteria, edge cases, what not to do), picks writers and reviewers, and checks the real output before you
ever see it. The rules were written by one developer for their own daily work and are shared as they are.

## New in 1.6.0

- **Build order** (`rules/lead-team.md`): before the first file of a new product or a Medium or Big feature, the plan
  lists the steps in the order they are built and why: what is stored, who owns it and who may see it; one thin path
  that works from end to end; the features, each complete with its empty, loading, offline and error states; last, what
  spans the whole.
- **"Nobody told me" is never an answer** (`rules/lead-brief.md`): what a specialist would know is the lead's to find;
  of what a specialist needs, you are asked only for facts you alone know.
- **Every row has an owner** (`rules/encryption.md`): where an app, page or game reaches a database or storage directly,
  the provider's own access rules are on from the file that creates the table, deny by default, and are proved by a kept
  test as the owner of the data, another user, a guest and nobody.
- **The promise list and the blind run** (`rules/features-and-screens.md`): the yes-or-no checks of each request that say
  what a user can do, see or get are kept as numbered promises with a test from outside; a fresh reviewer who never saw
  the code tries them when a Medium or Big feature or a new one-page product lands. Delivery reports give the counts.
- **One-page product from scratch** (`rules/lead-team.md`): a lighter size for a whole new product of one screen, page or
  file. In Medium work the tests are written while the writer builds, then review and the blind run start together.
- **Plans you already pay for** (`rules/paid-services.md`): a feature of such a plan needs only one plain line when the
  page says it is included and cannot bill beyond the allowance and your picture shows extra usage off.
- **Browser storage** (`rules/encryption.md`): a page keeps on your device only what must survive a reload, and never a
  password, card data or a secret key. It is not encrypted there by default: a browser has no keystore, and the security review decides case by case.
- **The `expert-brief` skill** (`skills/expert-brief/`): how the lead carries out the eight steps: a seven-part brief for
  an agent, a check of its own work before anyone else looks, a table for surprising results and a source map. With the guards on,
  the session check puts it in front of the lead at every start, resume and fork of a main session, and again after a compaction (not after /clear); you do not type it and you do not see it.

## New in 1.5.0

- **Understood like a specialist** (`rules/lead-brief.md`, the 12th rule file): for every request, the smallest too, the
  lead settles eight steps before anything is made or changed. It finds the goal behind your words, opens the thing you
  mean and looks at it as you see it (a complaint about a fault or about speed is reproduced or measured first), names it
  as a specialist would, and fixes the level: never the simplest version by default, and honest about where this PC, the
  tools or the time fall short. Where your words allow two readings it chooses the everyday one and tells you; it asks
  only when nothing makes one reading likelier or a wrong guess would be costly, as one question with numbered choices and
  its recommendation first. Facts only you know (names, prices, dates) are never made up. It writes down how the work
  will count as done, with at least one check you can make yourself without code, picks the best tool for the job
  instead of the first one, and then says it all back in one plain line per wish, before the work and never only in the
  final report. Small work and bug fixes go on at once (you can stop them); a Medium new feature and all Big work wait
  for your yes to the plan. When you have to say "I did not mean that", it counts as the team's mistake; after a second
  miss on one request nothing more is built until you have said yes to an example.
- **The lead's own ideas** (`rules/lead-brief.md`): once the lead understands your project, whenever it sees a feature
  missing that nobody asked for, and only then, it offers at most three numbered ideas, the most useful first. Each one
  says what you would gain, what a user runs into without it, roughly how long until you can try it and, if there is
  any, what it would cost, what data would leave the device or what the law would ask. You answer "1 and 3", "all" or
  "none"; nothing is built before you pick it. At most one list a working day, it never holds up the work you asked
  for, and an idea you passed over is not offered again unless you ask or the reason you passed it over is gone. A bug, a security or data-loss hole, and
  whatever the asked work needs to be complete are not ideas: they are done without asking.

## New in 1.4.0

- **An honest verdict, no empty praise** (`CLAUDE.md` section 1): when you bring an idea, the lead first understands why
  you want it, then says whether it is good, middling or poor and why, its biggest risk, and a better way if one exists.
  If you still choose your way, it does it without arguing again.
- **A second pair of eyes before you see anything** (`rules/features-and-screens.md`): nothing is put before you as ready
  (a picture, a screen, a text, a playable build, a "done") until an agent that did not make it has examined the real
  result. What reaches you says who looked, what was found and fixed, and what nobody checked.
- **Green is never bought by removing what the app does** (`rules/builds-and-locks.md`): an error, a warning or a red
  test is repaired at its cause. The fix never deletes, comments out, empties or switches off the feature, text, setting
  or test the error sits in. If there is no other way, the agent stops and the lead tells you what would go away. A fix
  is reported with the test counts before and after.
- **No surprise bill** (`rules/paid-services.md`, the 11th rule file): before a service that can cost money is connected,
  free plans included, the lead reads the provider's own page that day and tells you the monthly estimate, the most you
  can lose and what stops working at the limit, and waits for your yes. A budget that only sends an alert is never called
  a limit. Only you enter payment details, and tests never spend.
- **Phones, tablets and foldables alike** (`rules/android-ios.md`): every mobile app, game or book is planned for all of
  them from its first sketch, with a layout made for a wide window, and keeps your place when the device is folded,
  unfolded or turned.
- **Finger test** (`rules/android-ios.md`): scripted tests act many times a second and pass where a finger fails. After
  they are green, the main actions are repeated through the system's own touch path, one at a time at a person's pace,
  each followed by a screenshot. On your own phone only the lead runs it, and only when the phone lets the PC send
  touches; otherwise the report says it was not run.
- **Three review rounds** instead of two (`rules/lead-team.md`): what still stands after them is told to you plainly and
  never shown as done.
- **First meeting** (`rules/upkeep.md`): the lead introduces itself at your first session, asks your name and fills in
  the Owner Profile of your own copy.

## All features

- **Expert brief:** your everyday words become a specialist's brief before any agent starts, for the smallest job too, by the eight steps of `rules/lead-brief.md` (`CLAUDE.md` section 3, step 1).
- **A short core and 12 rule files:** `CLAUDE.md` holds only what every session and every sub-agent needs every time (it has a size limit that is checked). Everything else lives in `rules/` and loads by itself only when a matching file is opened: Android and iOS, web and PHP, builds and locks, copies and claims, features and screens, legal and licences, paid services, encryption, the lead's brief and ideas, the lead's team rules, skills and plugins, upkeep. A table at the top of the core says which file to read before which work.
- **One skill for the lead:** `skills/expert-brief/` holds how to carry out the eight steps; where it and a rule file differ, the rule file wins.
- **Build order and promise list:** a plan says in which order things are built, and what you asked for is kept as numbered promises that are tried again from outside (`rules/lead-team.md`, `rules/features-and-screens.md`).
- **Rule inventory:** every sentence, table row and heading of the core and the rule files has a numbered entry. A sentence that is lost, doubled, moved or changed without a record makes the rules check fail at the next session start, so the rules cannot erode unseen.
- **Four automatic guards** (hooks: three run before a tool call, one at session start): a device and build guard, a roster guard, a delete guard and a session check. They stop what an agent may forget; see [The four guards](guards.md) for what each one stops and what it does **not** see.
- **Working Discipline:** one shared block in `CLAUDE.md` section 4 that every agent follows (agents load `CLAUDE.md` themselves, so the agent files stay short): better the brief, fix what you find on the way, time limits and honest status, stay in scope, consistency, know your limits, sources first, no bad work or wasted quota.
- **Certainty gate:** an agent reports "done" only with evidence per claim (the command it ran and its result). Known weak spots are checked before every report: warnings (proven by a real non-quiet build plus lint), fixes (what the fix removed, test counts before and after), user data (damaged file, newer format, double restore, crash mid-write), real use on the real device, the owner's words (built as meant, naming the reading chosen), generated content (separate native-level review), and on a phone or emulator device tests (a test that never ran is "not run"), crashes, a real renderer and shared machines.
- **One lock tool:** builds, tests and device work run under one shared, tested lock tool (`tools/lock.ps1`), so parallel agents and sessions take turns on a phone, an emulator or a project build instead of crashing each other. A session claims a task before it changes files, and a writer works in its own copy that comes home in one checked step (`tools/copy-home.ps1`).
- **Fast lane for small visible changes:** a change to what is shown only (a text, a colour, an icon, spacing) is made in minutes, gets one short look by a second agent and is shown to you as a picture; the heavy steps (independent review, full test suite, whole-app tour, install, commit) then run once for all waiting changes together.
- **Red-team security agent:** `security-auditor` attacks your own app and services (never third-party systems, production data or your phone), proves each weakness with a reproducible attack, fixes the root cause, keeps the attack as a regression test, and its fixes get an independent `code-reviewer` pass.
- **Post-quantum encryption by default** (`rules/encryption.md`): key exchanges that protect user data use hybrid ML-KEM (X25519 + ML-KEM-768); the data itself AES-256-GCM or ChaCha20-Poly1305; on a phone, on-device data under a platform-keystore key; a page in a browser has no such keystore, so what it keeps there is not encrypted by default and the security review decides case by case.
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
- **Backup of the setup:** `tools/backup.ps1` keeps one-file packages of your Claude setup (rules, agents, tools, guards, settings without secret values, lessons, per-project memory) and can put one back after a format. Read [Backup](safety-and-backup.md#backup-what-happens-by-itself) before you switch the session check on.
- **Settings watch and safety settings example:** at session start Claude checks your Claude Code settings and tells you in one line what is off; `settings.example.json` holds an optional permission set and the hooks block that switches the guards on.

## The full flow

```mermaid
flowchart TD
    A[Your request in plain words] --> B[Expert brief by project-lead]
    B --> C[Research: law, licences, open-source projects, competitors]
    C --> D[Plan + wireframe]
    D --> E{Your approval}
    E -->|yes| F[Writer and reviewer pairs]
    E -->|changes| D
    F --> G[Real-life checks and critic self-review]
    G --> S[Second pair of eyes: an agent that did not make it]
    S -->|blocker or major finding, at most 3 rounds| F
    S --> H[Picture first, your OK]
    H --> I[Tests: only what the change touches, then the full suite, device tests and finger test]
    I --> R[Independent review of the whole build]
    R --> J[Install on the test device]
    J --> K[git status / diff summary]
    K --> L{Your approval}
    L -->|yes| M[Commit]
```

This is the path of a medium or big feature. Small tasks and bug fixes skip the plan and its approval and start at once.

Sub-agents load your `~/.claude/CLAUDE.md` on their own (see the Claude Code
[sub-agents documentation](https://code.claude.com/docs/en/sub-agents)). That is why the agent files are short: shared
rules such as the Working Discipline live once in `CLAUDE.md`, and each agent file only holds that role's own rules.
A rule file in `~/.claude/rules/` starts with a `paths:` list and loads by itself when a session opens a file that
matches it; the core's table tells an agent which rule file to read first when none was loaded.

More detail: [how-it-works.md](how-it-works.md).
