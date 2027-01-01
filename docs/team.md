# The 26 agents

English | [Türkçe](team.tr.md)

[Back to the front page](../README.md)

Agent files live in `~/.claude/agents/` after you install them. Model, effort and tools below are read from each file's
frontmatter. Access legend: **RW** = has the Edit/Write tools, **RO** = no Edit/Write tools; **Bash** = shell,
**Web** = WebFetch (plus WebSearch where listed), **Docs** = the context7 documentation tools.

| Agent | Role | Kind | Model | Effort | Access |
|---|---|---|---|---|---|
| `project-lead` | Orchestrates the team, writes the expert brief (with the `expert-brief` skill), enforces approval gates | Lead | inherit | - | RW, Bash, Agent, Web (+WebSearch), Docs |
| `android-developer` | Native Android and Kotlin Multiplatform (Kotlin, Jetpack Compose) app code, with tests | Core writer | opus | high | RW, Bash, Web, Docs |
| `ios-developer` | iOS (Swift, SwiftUI, KMP shared code), parity with Android | Core writer | opus | high | RW, Bash, Web, Docs |
| `web-developer` | Web front ends and PHP/JS sites, security first | Core writer | opus | high | RW, Bash, Web, Docs |
| `backend-developer` | Servers, APIs, cloud functions, databases | Core writer | opus | high | RW, Bash, Web, Docs |
| `ai-ml-engineer` | On-device AI: speech, voice grammars, ML models, prompts and evaluation sets | Core writer | opus | high | RW, Bash, Web (+WebSearch), Docs |
| `test-engineer` | Automated tests and fixtures; bugs reproduced as failing tests first; tests from outside for promises | Core writer | sonnet | xhigh | RW, Bash, Web, Docs |
| `data-asset-engineer` | Data pipelines, build scripts, licensed assets with size budgets | Core writer | sonnet | medium | RW, Bash, Web, Docs |
| `localization-ux-writer` | App copy, translations, voice phrases, store texts | Core writer | sonnet | medium | RW, Bash, Web |
| `docs-writer` | README, CHANGELOG, handoff notes, listing and policy drafts | Core writer | sonnet | medium | RW, Web |
| `devops-engineer` | Build, CI/CD, signing, store packaging, size budgets | Core writer | opus | high | RW, Bash, Web, Docs |
| `security-auditor` | Red team: attacks your own app and services, then fixes and re-tests; web/PHP and mobile security, privacy-law compliance, secrets | Core writer | fable | high | RW, Bash, Web (+WebSearch), Docs |
| `code-reviewer` | Independent review before install or commit: bugs and data-loss paths first, then tests, change control, warnings, root-cause quality; database access rules when the change touches them | Core reviewer | opus | high | RO, Bash, Web, Docs |
| `qa-accessibility-lead` | Automated tests, ISO/IEC 25010, WCAG, offline and error resilience; the blind run (tries promises without seeing the code) | Core reviewer | sonnet | high | RO, Bash, Web, Docs |
| `ui-ux-architect` | Wireframes (ASCII, Mermaid, SVG) before code; interface design | Core reviewer | opus | high | RO, Web, Docs |
| `legal-ip-advisor` | Copyright, trademark, licence and privacy-law risks | Core reviewer | sonnet | xhigh | RO, Web (+WebSearch), Docs |
| `performance-optimizer` | Bundle size, Lighthouse, memory and frame rate | Core reviewer | sonnet | medium | RO, Bash, Web, Docs |
| `mobile-store-specialist` | Android/iOS parity, store compliance, age ratings | Core reviewer | sonnet | high | RO, Bash, Web (+WebSearch), Docs |
| `competitor-analyst` | Benchmarks competing apps, games and sites | Core reviewer | sonnet | medium | RO, Web (+WebSearch) |
| `growth-aso-seo` | Store listing optimisation, technical SEO, launch readiness | Core reviewer | sonnet | medium | RO, Web (+WebSearch) |
| `release-git-manager` | Dependency versions, `git status`/diff audits, git approval gate | Core reviewer | sonnet | medium | RO, Bash, Web, Docs |
| `content-writer` | Blog, social, e-mail and YouTube script copy | Bench writer | sonnet | medium | RW, Web (+WebSearch) |
| `video-producer` | Video/audio pipelines, subtitles, YouTube API automation | Bench writer | sonnet | medium | RW, Bash, Web (+WebSearch), Docs |
| `game-developer` | Original games (Godot, Unity, web), with tests | Bench writer | opus | high | RW, Bash, Web (+WebSearch), Docs |
| `visual-designer` | Original SVG icons, logos, design tokens, thumbnails | Bench writer | opus | high | RW, Bash, Web |
| `data-analyst` | SQL, spreadsheets, dashboards, privacy-safe analytics | Bench writer | sonnet | high | RW, Bash, Web, Docs |

The roster is 1 lead, 11 core writers, 9 core reviewers and 5 bench writers. Every writer has at least one reviewer
(`security-auditor` writes its own fixes, and an independent `code-reviewer` checks them); the pairing by project type
is the table in [`rules/lead-team.md`](../rules/lead-team.md). The bench writers are called only when a project needs
them. At most 21 agents run at once.

Every agent names its model and effort explicitly (only `project-lead` inherits the session's), so a session that runs
on a dearer or cheaper model does not silently change the whole team; the lead may lower or raise them per task. How the
models are chosen, and what to do if your Claude Code has no model called `fable`: [faq.md](faq.md#how-are-the-model-and-effort-chosen).
