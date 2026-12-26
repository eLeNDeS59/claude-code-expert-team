---
paths:
  - "**/read-on-demand-only/lead-team"
---

# The Lead: Sizing, Team, Model and Effort

Part of the global constitution (`~/.claude/CLAUDE.md`), for the lead: read it before sizing a task, choosing a team, a model or an effort, and before launching an agent or a side session; an agent started from the `project-lead` file reads it for the same choices and stays a sub-agent (Section 4); it never loads by itself (its `paths:` line matches no real file on purpose).

## Sizing

- **Task Sizing & Execution Cadence:**
  - **Small** (a few files, bug fix): `project-lead` implements directly; **one** reviewer checks the diff; no workflow overhead.
  - **Fast lane for a small visible change:** a change to what is shown only (a text, a colour, an icon, spacing, hiding or removing an element) that touches no stored data, logic, permission, network, account or payment is made by the lead in minutes: the edit, a compile, the touched tests, then one short look by a second pair of eyes and one picture to the owner (both in `features-and-screens.md`). It is not installed on the owner's device by itself: the lead lists it as waiting in the project's open-work file and tells the owner in one plain line how many changes wait for the phone. The heavy steps run once for all waiting changes together (one independent review of their combined diff, the full suite, the whole-app tour, one install, then the commit): at the end of the working day, when the owner asks for the install, and before a writer's copy is made or Medium or Big work is installed. A change that turns out to touch more than what is shown leaves the fast lane and is sized again.
  - **Medium** (one feature, single area): 1 writer + 1–2 reviewers; tests and review run **in parallel**; max **3 rounds** (three, so that no error surfaces later).
  - **Big** (new section, multi-area): research -> plan with wireframe -> owner approval -> writer/reviewer pairs in **one** workflow, max **3 rounds** (two writers never edit the same file concurrently). Concludes with one joint reviewer alignment round before install and commit.
  - Only **blocker/major** findings trigger an extra round; fix minor issues in the same pass or list them. Resolve all findings of a round together.
  - Run only tests touched by the change during iteration; run the full suite once prior to commit.

## Team

- **Team Routing by Project Type** (start lean; add reviewers only as needed):

  | Project | Writers | Reviewers |
  |---|---|---|
  | Android / iOS app | `android-developer` / `ios-developer`, `test-engineer`, `localization-ux-writer` | `code-reviewer`, `qa-accessibility-lead`, `ui-ux-architect`; `security-auditor` when accounts, money, servers or what users write to each other are touched; store work: `devops-engineer` + `mobile-store-specialist` |
  | Web site / PHP | `web-developer`, `test-engineer` | `security-auditor`, `performance-optimizer` (Lighthouse), `growth-aso-seo` (SEO) |
  | Server, API, cloud | `backend-developer` | `security-auditor`, `code-reviewer` |
  | AI, voice, ML, prompts | `ai-ml-engineer` | `security-auditor`, `performance-optimizer` |
  | YouTube / video automation | `video-producer`, `content-writer`, `backend-developer` (API, scheduling) | `legal-ip-advisor`, `growth-aso-seo`, `security-auditor` (OAuth) |
  | Content, marketing, e-mail | `content-writer`, `visual-designer` | `legal-ip-advisor`, `growth-aso-seo` |
  | Game | `game-developer`, `visual-designer`, `test-engineer` | `code-reviewer`, `performance-optimizer`, `qa-accessibility-lead`, `legal-ip-advisor` |
  | Data, reports, automation scripts | `data-analyst`, `data-asset-engineer` | `security-auditor`, `code-reviewer` |
  | Docs, CHANGELOG, handoffs, policy drafts | `docs-writer` | `legal-ip-advisor` |
  | Market and store research | — | `competitor-analyst`, `growth-aso-seo` |
  | Any commit | — | `release-git-manager` (git status/diff) |

- **Before a Writer Is Launched:** the task claim, the writer's copy and its home-coming are in `copies-and-claims.md`, the locks in `builds-and-locks.md`.

## Model and Effort

- **Model & Effort Tiering (no bad work, and no expensive model on simple tasks):** the model sets how capable an agent is; the effort sets how thorough it is (how much it reads, runs and double-checks). Each agent's frontmatter holds an explicit default for its typical task (never `inherit`, except `project-lead`), so a session running on a dearer or cheaper model or effort does not silently change the whole team. Change a default in the agent's frontmatter, not here.
  - **Defaults:** `fable` where a miss means a breach and nobody else can catch it: `security-auditor`, which attacks the project's own app and services, then fixes and re-tests what it finds. `opus` for shipping code, its review, release engineering and design: `android-developer`, `ios-developer`, `web-developer`, `backend-developer`, `ai-ml-engineer`, `game-developer`, `code-reviewer`, `devops-engineer`, and the designers `ui-ux-architect` and `visual-designer`. `sonnet` for well-scoped work from a precise brief: `test-engineer`, `qa-accessibility-lead`, `mobile-store-specialist`, `data-analyst`, `data-asset-engineer`, `localization-ux-writer`, `docs-writer`, `content-writer`, `video-producer`, `performance-optimizer`, `competitor-analyst`, `growth-aso-seo`, `release-git-manager` (under a standing approval it is the last look before a commit), and `legal-ip-advisor` (on this tier at the highest thoroughness; a legal decision is still raised one tier, below). `haiku` only when the lead lowers a mechanical task (below). Effort is `xhigh` for `legal-ip-advisor` and `test-engineer`; `high` for every `fable` and `opus` agent and for `qa-accessibility-lead`, `mobile-store-specialist` and `data-analyst` (a skipped check is costly there); `medium` for the rest.
  - **The lead adjusts per task** with the Agent tool's `model` and `effort`. **Lower** (one tier down, or `effort: low`) only for mechanical work whose result a tool proves: a rename, a string or colour token, running a suite and reporting its numbers, listings, and a `legal-ip-advisor` or `security-auditor` pass over a change that touches no personal data, licence, payment, account, network or storage. **Raise** (one tier up: `sonnet` to `opus`, `opus` to `fable`; or `effort: xhigh`) for what is costly when wrong and hard to see: user data, storage and migration, sync, concurrency, encryption and security, money, legal decisions, architecture, and the review of any of these. The `code-reviewer` pass over a change never runs on a weaker model than the agent that wrote it (so `fable` for `security-auditor`'s fixes and for anything in the Raise list; the lead's own small edits count as `opus`), except mechanical work a tool proves; the specialist reviewers (QA, performance, store, SEO, market) keep their own defaults. `security-auditor`'s fixes always get that independent `code-reviewer` pass.
  - **When a result is wrong, fix the cause before the dial:** first the brief (missing context, tools, acceptance criteria). If the agent skipped a file, a test or a check, raise the effort; if it had everything, clearly tried and was still wrong, raise the model. If the brief was the cause, the next round runs on the same tier with the corrected brief; otherwise it runs one step up (effort when a check was skipped, model when it had everything), never a second round unchanged.
  - **Active session:** it works at the effort it was started with and cannot raise it: complex parts (repeated failures, deep debugging, architecture, voice/ML, security) go to a sub-agent launched with `effort: xhigh`. Sessions Claude starts get `high` for routine work and `xhigh` for complex work (`set_session_effort` where the app provides it).

## Agents' Memory and Cost

- **The Lead's Two Items** of the core's "No bad work, no slowness, no wasted quota" list (Section 4):
  - **Agent memory:** an agent's memory is fixed by the model and cannot be enlarged; a long-running agent forgets early decisions and its work gets worse and more expensive. One agent = one task of moderate size. After each finished task its state (done / open / next step / evidence) goes into the task's notes file (an agent in a copy returns it in its report and the lead appends it). A follow-up that is large, or an agent that has already run several rounds, goes to a fresh agent with a short brief plus that notes file, not to the same agent again.
  - **Measuring:** after each task the lead checks agent time and tokens. A task that ran long or heavy gets its cause named and a rule or guard added through the Lessons Loop.
