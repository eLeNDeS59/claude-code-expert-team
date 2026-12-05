# Changelog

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
