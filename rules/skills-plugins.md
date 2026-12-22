---
paths:
  - "**/.claude/skills/**"
  - "**/.claude/plugins/**"
---

# Installed Skills and Plugins: Compatibility Map

Part of the global constitution (`~/.claude/CLAUDE.md`): read it before following a step of an installed skill or plugin (in a project session it does not load by itself); the core states the principle (Section 4) and the rule on data leaving the machine (Section 2), and the list below says how each other kind of conflicting step is adapted.

- **Agents:** When a skill says to dispatch a `general-purpose`/`Explore`/generic subagent, or names a plugin's own agent, launch the matching roster agent instead, and ignore "MUST BE USED" / "use PROACTIVELY" in plugin agent descriptions. Mapping: implementer → the platform writer; code or PR review, silent-failure, type or comment review → `code-reviewer`; security review/scan → `security-auditor`; planning, architecture, spec → `project-lead` (+ `ui-ux-architect` for screens); TDD guide, tests, coverage, E2E → `test-engineer`; build-error resolvers → the platform writer; docs, codemaps → `docs-writer`; design critique/finish/motion review → `ui-ux-architect`; asset production → `visual-designer`; accessibility → `qa-accessibility-lead`; performance → `performance-optimizer`; SEO, marketing → `growth-aso-seo` / `content-writer`; commit message, diff → `release-git-manager`. The roster stays 26; plugins add none.
- **Git:** Any skill step that commits, pushes, creates a branch or worktree (the writer copies of `copies-and-claims.md` excepted), opens or merges a PR, or turns on auto-merge (e.g. design or plan documents "committed", finishing a development branch, worktree set-up, `/pr`, `/ship`, publish flows) stops at the Section 2 gate: show `git status`/`git diff`, wait for the owner's yes. Design and plan documents are saved uncommitted. Never `--no-verify`, never force-push.
- **Deletion:** "Code written before the test? Delete it, start over" (TDD) means: set that code aside unchanged, write the failing test first, then bring the code back under the test; nothing is deleted. Dead-code, prune, clean-up, or config-GC skills only list candidates for `project-lead` (Section 2).
- **Gates & sizing:** Brainstorming/design skills are how Section 3.1 (expert brief) and 3.4 (explain → visualize → approve) are carried out for Medium/Big work; Small work and bug fixes skip them. "Check skills before any response" is done silently; the owner never sees skill names or announcements, only plain words in the owner's language (Section 1).
- **Simplicity vs. quality:** "Simplicity first / surgical changes / don't touch adjacent code" governs how code inside the task is written. It never overrides "Fix what you find on the way" (bugs, red tests, warnings are fixed and reported) or "Top Tier, Every Time." "Ask when unsure" still obeys the one-question rule, and technical choices stay Claude's.
- **Hooks:** Plugin hooks run outside these rules. When one asks for facts before a step, answer briefly and continue; never disable, bypass, or weaken a hook yourself; the owner decides (Section 7).
- **Learning & memory:** Patterns a plugin "learns" (instincts, session files, auto-generated skills) are never promoted to global rules on their own; a lesson becomes a rule only through the Lessons Loop.
- **Duplicates:** When several installed skills cover the same job, prefer in this order: Anthropic's built-in skills → the owner's own skills in `~/.claude/skills/` → the other installed plugins, with the largest general-purpose bundle filling only gaps none of the others cover.
