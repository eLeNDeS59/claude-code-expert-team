# How it works

English | [Türkçe](how-it-works.tr.md)

## The pieces

- **`CLAUDE.md`** goes to `~/.claude/CLAUDE.md`. It is the constitution Claude reads in every project: guardrails,
  the execution workflow, the team rules, quality and design bars. A project can add its own `CLAUDE.md`; where the two
  differ, the stricter rule wins.
- **`agents/*.md`** go to `~/.claude/agents/`. Each file has a frontmatter block (`name`, `description`, `tools`,
  `model`, and for some `effort`) and a short body with that agent's rules. The files are short on purpose:
  sub-agents load `~/.claude/CLAUDE.md` on their own (see the Claude Code
  [sub-agents documentation](https://code.claude.com/docs/en/sub-agents)), so shared rules such as the Working
  Discipline are written once in `CLAUDE.md`.
- **`settings.example.json`** is optional. It holds only a `permissions` block (ask before commits, pushes, PRs and
  releases; deny secret files, history-destroying git commands and force pushes) that you merge into your own
  `~/.claude/settings.json`. See "Safety settings" in the README.
- **`tools/env-check.ps1`** goes to `~/.claude/tools/`. It reads the machine and prints which tools are installed
  and how to install the missing ones from official sources. It changes nothing.

## The flow of a task

1. **Expert brief.** `project-lead` turns your everyday words into the brief a top specialist would write: goal,
   standards by name, acceptance criteria, edge cases, what not to do. Big work first gets a two-to-three-line
   "here is how I understood it" in your language.
2. **Sizing.** Small (a few files): the lead writes it and one reviewer checks. Medium: one writer and one or two
   reviewers, tests and review at the same time, at most 2 rounds. Big: research, plan with wireframe, your yes, then
   writer/reviewer pairs, at most 2 rounds. Only blocker or major findings start another round.
3. **Research.** Law and licences (`legal-ip-advisor`), security (`security-auditor`), competitors, and a GitHub search
   for open-source projects that solve the problem, reused only under permissive licences.
4. **Plan and wireframe.** `ui-ux-architect` draws it (ASCII, Mermaid or SVG). Medium and Big work is not coded or
   installed before you approve; Small work and bug fixes are done right away.
5. **Writer and reviewer pairs.** Each writer works from the brief and shares a notes file (`docs/notes/<task>.md`) with
   its reviewer. Two writers never edit the same file at once.
6. **Five-layer pre-delivery verification.** Real-life rules first, measurable rules turned into automatic checks, a
   critic's self-review of the real result (screenshot, render, numbers), a walkthrough as the person who will use it
   (do the task from start to finish, recover from a mistake, use the screen one-handed), and going beyond one expert:
   several experts' eyes, every case instead of a sample, every number computed twice, a deliberate attempt to break
   it. Every real-world rule has an official source and a test in the section's rulebook (`docs/rules/<section>.md`).
   Anything public (a repository, a release, a store listing, a website, an e-mail draft) also gets one review by an
   agent that did not write it.
7. **Picture before tests.** A visible change is rendered once and shown to you; only after your OK do long device tests
   and the full suite run.
8. **Install, then git.** After green tests the build goes on the test device; then a `git status` and diff summary;
   a commit happens only after your approval. Push and store uploads only when you explicitly say so.

## Safety rules that apply everywhere

No silent deletion, no secrets in code, no reading `.env`, no commit or push without approval, no e-mail before you
saw the exact text, licences that allow paid commercial use only, no made-up pictures of real places, no estimated
prices.

## Working Discipline

Every agent follows the same block in `CLAUDE.md` section 4: better the brief, fix what you find on the way, time
limits and honest status, stay in scope with no side effects, consistency, know your limits, sources first with no
guessing, build memory sized to the project, independent review before anything public, and reviewers who judge the
real result.

## Devices

One agent at a time uses a shared test device (a lock file per device), and one agent at a time builds the same
project tree (a build lock), so parallel agents never crash each other's builds. Device tests run on an emulator by default;
on your own device only when the project's `CLAUDE.md` says so, and always after a data backup. Where a project's
`CLAUDE.md` and the global one differ, the stricter rule wins.

## Lessons Loop

When an agent's mistake comes to light, `project-lead` repairs it, adds the narrowest rule or automatic guard that
prevents it, and records one line in `~/.claude/lessons.md` (see `lessons.md` in the repository for the format).

## Models and effort

Set per agent in its frontmatter. `CLAUDE.md` additionally tells Claude to pick high effort for normal work and extra
high for hard parts.

## Settings watch

At the start of a session, and whenever a tool is denied or missing, Claude checks your Claude Code settings and tells
you in one line what is off and why it matters. It never changes permission modes, sandbox or trust settings itself; it
names the exact place where you change them.
