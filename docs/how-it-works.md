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

No agent deletes anything on its own: it lists what it wants to remove and `project-lead` decides, telling you in one
plain line what goes away from the screen and why (every removal stays recoverable from git; your own stored data is
never deleted without your explicit yes). No secrets in code, no reading `.env`, no commit or push without approval,
no e-mail before you saw the exact text, licences that allow paid commercial use only, no made-up pictures of real
places, no estimated prices. Key exchanges that protect user data use hybrid post-quantum encryption (X25519 +
ML-KEM-768), and the data itself AES-256-GCM or ChaCha20-Poly1305.

## Plain words

Questions and reports to you describe what you would see or lose (a screen, a button, a message, your data), why, and
Claude's recommendation, without code or file names. Technical choices are Claude's to make. If you read code, delete
that rule in `CLAUDE.md` section 1.

## Working Discipline

Every agent follows the same block in `CLAUDE.md` section 4: better the brief, fix what you find on the way, time
limits and honest status, stay in scope with no side effects, consistency, know your limits, sources first with no
guessing, app memory decided by Claude (bound the work, never just raise the heap), no bad work, no slowness and no
wasted quota (read only what is needed, reuse the agent that has the context, run only the touched tests, wait inside
one command, parallel work, briefs that carry the evidence), agent memory (one agent, one task of moderate size; a big
follow-up goes to a fresh agent with a short brief plus the notes file), build memory sized to the project,
independent review before anything public, and reviewers who judge the real result.

## Certainty gate

An agent reports something as done only with evidence for each claim: the command it ran and its result. Eight weak
spots found in real agents' work are checked before every report: device tests (a test that never ran is "not run",
never "passing"), warnings (proven by a non-quiet build that really recompiled, plus lint), user data (every storage
path tried against a damaged file, a newer format, restoring twice, restoring on a new phone after deletions and a
crash mid-write), real use (hardware and background features run the way a user runs them; motion nobody watched is
"not watched"), the owner's words (built as meant in daily life, naming the reading chosen when there are two),
generated content (a separate native-level review), crashes (crash records read after every install on a real device
plus a scripted stress pass; any crash blocks "done"), and shared machines (atomic locks, installs only to the locked
device by serial). The related delivery rules are in sections 5 and 6: build what was approved (the approved draft is
the model, compared side by side), no regressions (a whole-app tour before every install), a red test never rolls the
app back (decide which side is out of date; only a proven bug changes app code), delivery paths checked where they
are set (reminders and alarms check every switch that can silence them), and user data survives every exit.

## Security as a red team

`security-auditor` is a writer, not only a reviewer: it attacks the project's own app and services (on an emulator, a
local or test backend, your own cloud project; never third-party systems, production user data or your phone), proves
each weakness with a reproducible attack, fixes the root cause, keeps the attack as a regression test and re-runs it.
Every fix it writes gets an independent `code-reviewer` pass through `project-lead` before it ships.

## Skills and plugins

Skills and plugins are methods; `CLAUDE.md` is the law. Section 4 has a compatibility map: a skill step that would
dispatch a generic agent uses the matching roster agent instead; any step that commits, pushes or opens a PR stops at
your approval gate; "delete the code" steps set the code aside instead; skills that send code or data to outside
services run only after your yes. The roster stays at 26 agents.

## Devices

One agent at a time uses a shared test device (a lock file per device), and one agent at a time builds the same
project tree (a build lock), so parallel agents never crash each other's builds. Device tests run on an emulator by default;
on your own device only when the project's `CLAUDE.md` says so, and always after a data backup. Where a project's
`CLAUDE.md` and the global one differ, the stricter rule wins.

## Lessons Loop

When an agent's mistake comes to light, `project-lead` repairs it, adds the narrowest rule or automatic guard that
prevents it, and records one line in `~/.claude/lessons.md` (see `lessons.md` in the repository for the format).

## Models and effort

Set per agent in its frontmatter. Tiers: `inherit` (the session's model) for code that ships, `code-reviewer`,
`legal-ip-advisor`, `devops-engineer`, `project-lead` and the designers (`ui-ux-architect`, `visual-designer`); `fable`
for `security-auditor` (the red team); `sonnet` for tests, assets, copy, docs, QA, performance, store, market and the
other bench writers; `haiku` for the git summary. The roster is 1 lead, 11 core writers, 9 core reviewers and 5 bench
writers. `CLAUDE.md` additionally tells Claude to pick high effort for normal work and extra high for hard parts. If
your Claude Code has no model called `fable`, set `security-auditor` to `inherit`.

## Settings watch

At the start of a session, and whenever a tool is denied or missing, Claude checks your Claude Code settings and tells
you in one line what is off and why it matters. It never changes permission modes, sandbox or trust settings itself; it
names the exact place where you change them.
