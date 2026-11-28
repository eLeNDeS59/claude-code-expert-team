# Changelog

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
