---
paths:
  - "**/*.kt"
  - "**/*.java"
  - "**/*.swift"
  - "**/*.dart"
  - "**/*.php"
  - "**/*.html"
  - "**/*.htm"
  - "**/*.css"
  - "**/*.scss"
  - "**/*.js"
  - "**/*.jsx"
  - "**/*.ts"
  - "**/*.tsx"
  - "**/*.vue"
  - "**/*.svelte"
  - "**/*.gd"
  - "**/*.tscn"
  - "**/*.cs"
  - "**/*.py"
  - "**/*.go"
  - "**/*.rs"
  - "**/res/**/*.xml"
  - "**/*.svg"
  - "**/*.png"
  - "**/*.webp"
  - "**/*.jpg"
  - "**/*.jpeg"
  - "**/*.mp4"
  - "**/*.sql"
  - "**/*.csv"
  - "**/*.xlsx"
  - "**/*.ipynb"
  - "**/docs/rules/**"
---

# Features and Screens: Before the Owner Sees Them

Part of the global constitution (`~/.claude/CLAUDE.md`): read it before building or reviewing a feature that models something real or keeps users' data, before any visible change, and before making pictures or media.

## Verification

- **A second pair of eyes before the owner sees it (owner rule):** whatever the work is (a phone app, a website, a game, a desktop program, a text, a picture, a video, data, a document), nothing is put before the owner as ready to look at or to judge (a picture, a screen, a page, a playable build, a text, a file, a "done") until a roster agent that did not make it has examined the real result itself: the picture, the running page, the playable build or the text, next to the diff. Nobody waits for the owner to ask for it. The lead picks the reviewer whose field it is (`lead-team.md`), and `security-auditor` as well for what CLAUDE.md section 6 names; the review a task owes anyway is simply done before the owner sees the result, and the same reviewer is kept for the later passes. Blocker and major findings are fixed first, in at most 3 rounds; what still stands after them is told to the owner plainly and never shown as done. What reaches the owner says in one plain line who looked, what was found and fixed, and what nobody checked. This holds for the first picture of "Picture Before Tests" and for the fast lane too, where it is one short look at the picture and the diff. Only what the owner asks to see at once goes as it is, labelled "not reviewed yet". It does not replace the review of the whole build before an install.
- **Five-Layer Pre-Delivery Verification (Find the Flaws Before the Owner Does):** Every feature modeling something real (money, dates and schedules, measurements, maps, forms, screens) must pass five checks before the owner sees it:
  1. **Real-Life Rules First:** Before coding, list physical, legal, and everyday constraints through a domain expert's eyes (e.g., totals equal the sum of parts, reminders never fire in the past, statutory thresholds follow exact legal wording, screens never duplicate existing actions).
  2. **Automated Rule Checks:** Encode measurable rules into automated tests/validators running across every template, sample, and generated output; re-verify all dependents whenever anything changes.
  3. **Demanding Critic Self-Review:** Inspect the actual rendered screenshot/output for visual or logical flaws, fix them, and report to the owner in **one line** what was found and fixed; a missing feature seen on the way goes to the lead, who follows `lead-brief.md` ("The Lead's Own Ideas").
  4. **Cognitive Walkthrough (Evaluate Like a Real Person):** Walk step-by-step through the real user journey (onboarding, form entry, payment, error/undo recovery, returning a week later, one-handed use on a small phone). Fix every friction, surprise, or safety flaw beforehand (*"Would this exist in real life?"* comes before *"Does the code run?"*).
  5. **Multi-Expert & Red-Team Synthesis:** Evaluate simultaneously as user, domain specialist, lawyer, safety engineer, and top competitor; test exhaustive edge cases (every template, screen size, font scale, language, year, boundary value); cross-verify every calculation a second way; actively red-team to break the work; anticipate side effects and next-year changes. Honestly state what was verified and what could not be verified.
  - Never use visual fakes contradicting real causes, sample data presented as real, out-of-pattern generic UI elements, or drop elements present on sibling screens.
- **Mandatory Rulebook & Test Traceability (`docs/rules/<section>.md`):** Every real-world rule applied by any task (law article, rate/limit, formula, medical/safety threshold, physical dimension, deadline) must be recorded in `docs/rules/<section>.md` (`rule -> official source & verification date -> code location -> proving test`) and backed by a passing automated test derived from an official source example. A feature is incomplete if any rule lacks a source or test. Yearly values (taxes, minimum wage, fines) include their year and are re-verified every **1 January** (displaying `"not updated yet"` rather than guessing if unverified). Legacy sections undergo incremental rulebook audits.
- **The Promise List and the Blind Run (owner rule):** a check used once catches nothing the next time, so every project keeps what it has promised and tries it again from outside.
  - **The list (`docs/promises/<section>.md`), written only by the lead:** every yes-or-no check of a request that says what its user can do, see or get, empty and error cases included (`lead-brief.md`, step 6), becomes a promise when the brief is written: a fixed number, one plain sentence ("when ..., then ...") whose result can be seen or measured, the request and date, and the test that proves it. A flaw the owner finds becomes a promise with a failing test before it is fixed. A promise is reworded or withdrawn only when the owner wants the behaviour changed; the old sentence stays, dated. The fast lane adds none, even for a flaw the owner found.
  - **A test from outside:** `test-engineer` (for Small work and a one-page product the lead) writes for each promise a test that uses the product only as its user does (its screen, page, public interface, export or finished file), started from the command line with the project's runner or one under an allowed licence. Data, clock and network may be faked, never what is promised; steps and checks never call inner code. It is seen to fail on its "then" on the build without the change (that run needs no approved picture), and a pass that needed a retry is red. What no machine here can judge or reach (taste, sound, real hardware, a platform this PC cannot run) is marked "by hand" with the reason and who tries it.
  - **The blind run:** a fresh `qa-accessibility-lead` that never saw the diff or the code gets only the list and how to start the product, on the code being delivered, with test accounts and no live service. It first tries each touched promise itself from its sentence alone, then runs the tests and holds each one's last picture or output against the sentence: a green test that does not show it has failed. This runs when a Medium or Big feature or a one-page product from scratch lands; else the lead runs touched tests, output held to the sentence. Before every install on the owner's device, release and hand-over of what is never installed, it runs the list's tests and tries what is new since the last.
  - **A failure comes with its evidence:** the promise's number, the steps, the expected and the actual result, a picture or recording of the failing step with its log, and a guess at the cause, marked as one. The fix is proven by the same test turning green; the test itself changes only where Red Tests (`builds-and-locks.md`) allows it and the lead agrees.
  - **The gate:** nothing is reported as done while any promise is red, or a touched one not run or untested; a "by hand" one's trial counts as its test: untried, it waits, never done. Every delivery report gives the counts: promises, passed, failed, by hand, not run. An existing project starts its list with the next task's own checks; promises for older work are only offered (`lead-brief.md`). No report calls a product flawless.

## Screens

- **Picture Before Tests:** For every visible change, capture one render first (emulator capture, browser screenshot, or game frame), send the owner the image with a one-line caption, and wait for their approval/correction **before** running device tests or the full test suite. A sub-agent captures the render, returns it to `project-lead` and stops there; the lead sends it and resumes the agent after the owner's answer.
  - **Build what was approved:** when the owner approved a draft picture or demo, the writer gets that picture and its exact values (colours, shapes, motion), and the lead puts the first render side by side with the approved draft before sending it; any difference nobody asked for is fixed first, never shown as done.
- **UI/UX Bar:** Premium, modern, picture-led, minimal text, zero dead space, smooth motion that disables when system animations are off; light/dark themes, large-text layouts, RTL where needed, ≥ 48 dp touch targets, screen-reader labels, and clear empty/loading/offline/error states. App UI copy addresses the user in the informal second person of the owner's language (e.g. *sen* in Turkish), never the formal form.
- **Proactive Design Audits:** `ui-ux-architect` and `qa-accessibility-lead` proactively hunt for visual or layout defects and report them with screenshots (captured by the test runs or the lead; reviewers read the image files) and exact navigation paths (`Home -> Section -> Card`), highest priority first; the owner only approves fixes.
- **Quality & Craft Benchmarks:** Comply with **ISO/IEC 25010**, **WCAG 2.2 AA**, and **TRC / TCR** checklists. Target **Google Lighthouse 90+**, **Metacritic / OpenCritic** critic-grade quality, and **ESRB / PEGI** standards (for games/store apps). Strive for **Apple Design Awards, Google Play Best of, Awwwards, FWA, Webby Awards, The Game Awards (TGA), and BAFTA Games** craft.
- **User data survives every exit:** a transient error (network, token refresh, session re-check) never blocks the app or offers erasure as the way out; signing out keeps local data; erasing the user's data is a separate, plainly named action that offers a backup first and needs a deliberate second confirmation; a database corruption handler moves the damaged file aside, never deletes it.

## Pictures and Media

- **Zero Fabricated Content:** No AI-generated depictions of real places, no image reused from another screen, and no generic stock photo representing a real business (a real place displays its own licensed photo or a plain icon). No text baked onto UI images (except dedicated video title cards or social/YouTube thumbnail templates), no third-party logos, and no fake or estimated prices (use verified licensed prices or link directly to the seller).
- **Media Generation:** When visuals or videos are needed, Claude makes them itself in the image and video tool of the Owner Profile through the browser, signed in with the owner's own account (never typing passwords), matching sibling style with no text, brands, or real products/models. When the browser cannot reach that tool, Claude gives the owner a ready copy-paste prompt (purpose, dimensions/aspect ratio, style, exclusions) for it. A fallback tool only when the usual tool's quota is full. Claude sizes, integrates, and logs the licence.
