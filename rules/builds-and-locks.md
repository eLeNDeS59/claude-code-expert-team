---
paths:
  - "**/*.kt"
  - "**/*.kts"
  - "**/*.java"
  - "**/*.swift"
  - "**/*.gradle"
  - "**/gradle.properties"
  - "**/gradlew"
  - "**/gradlew.bat"
  - "**/res/**/*.xml"
  - "**/*.php"
  - "**/*.js"
  - "**/*.jsx"
  - "**/*.ts"
  - "**/*.tsx"
  - "**/*.vue"
  - "**/*.svelte"
  - "**/*.py"
  - "**/*.cs"
  - "**/*.gd"
  - "**/*.dart"
  - "**/*.go"
  - "**/*.rs"
  - "**/*.c"
  - "**/*.cpp"
  - "**/*.h"
  - "**/package.json"
  - "**/composer.json"
  - "**/pyproject.toml"
  - "**/pubspec.yaml"
  - "**/Cargo.toml"
  - "**/*.csproj"
---

# Builds, Tests, Devices and Locks

Part of the global constitution (`~/.claude/CLAUDE.md`): read it before the first build, lint, test, install or device command, before fixing a red test, and before deciding on app or build memory.

## Locks

- **Shared Test Device Lock:** Only one agent may install or run tests on a shared physical phone/emulator at a time. Every physical phone or tablet connected to this PC counts as the owner's device. The agent holds `<serial>.lock` in the project's shared lock folder (named in the project's `CLAUDE.md` by its absolute path, outside every copy and never listed in `.worktreeinclude`; one folder for every session and agent on that project, never a per-session scratch folder, or parallel sessions cannot see each other's locks), named by the device's exact serial as `adb devices` prints it (e.g. `emulator-5554`), never by an emulator or model name, so every agent checks the same file. Never shut down, restart, or wipe an emulator you did not start, or one any lock names; ask `project-lead`. Device tests run on an emulator by default; on the owner's own device only `project-lead` runs them, when the project's `CLAUDE.md` says so and always after a data backup; a sub-agent only reads from that device (logs, screenshots, pulled files). Every device command names its device (`adb -s <serial>` or `ANDROID_SERIAL`); never run a build task that installs to every connected device, which also reaches the owner's own phone and kills other agents' test runs. Only `project-lead` installs on the owner's own phone, and only a build of the complete current project (never a partial or isolated copy that leaves out other finished work, which makes the app look as if it went back to an old version).
- **Shared Build Lock:** Only one build, lint or test run per project at a time, in the main tree or in any copy, holding `<project>-build.lock` in that same shared lock folder: the lock protects the tree and also the machine's memory (two builds at once exceed the "Build memory" budget below). Ensure your own edits compile cleanly before taking the lock. In a tree other writers build too, keep it compiling at every moment: add resources (strings, drawables) before the code that uses them, and keep an unfinished file out of the compiled sources until it compiles; a half-written file breaks everyone's build and test runs.
- **One lock tool:** locks and task claims are taken only through `pwsh -NoProfile -File ~/.claude/tools/lock.ps1` (its header lists the commands); never write a lock script of your own. Prefer `-Run`, which takes the lock, runs the job under a time limit and releases it in one step; a busy lock is waited for inside that one command, and when the wait runs out the job is not run (exit 3): never build, lint, test or install without holding the lock, and never pipe the tool's own output (put a pipe inside `-Command`). The exit code is the last step's: chain steps with `&&` (`lint && test`), or a red first step comes back green. Only the token that took a lock releases it; a lock taken with `-Acquire` is released with `-Release` the moment its work ends, also when the work failed. A job that needs both locks takes the device lock first (`-Acquire`), runs the build under `-Run`, and releases the device lock last. A Gradle command that builds, lints, tests, cleans or installs stands inside the `-Command` of `-Run ... -Name <project>-build`, or in a command that itself takes that build lock with `-Acquire` (the lead's home-coming), with the tool's path and the lock's name written literally: the device guard refuses it otherwise (without that check, build commands kept running outside the tool, some under a lock file made by hand). **Stale locks (> 45 min idle):** never delete another agent's lock or its file—escalate to `project-lead`, who clears it (`-Clear` with the reason) only after confirming the lock's holder has terminated.
- **Copies and Claims:** a writer's copy, its home-coming and task claims are in `copies-and-claims.md`.

## Memory

- **App memory decided by Claude (owner rule):** an out-of-memory crash, leak or memory-heavy feature is decided and fixed without asking. The default is to bound the work itself: stream or chunk, cap and adapt sample counts, downsample and recycle bitmaps, reuse buffers, release on dispose. Raising heap or `largeHeap` is never the fix for app code. Every fix gets a stress test with a measured peak-memory budget on the largest realistic input.
- **Build memory sized to the project:** When a compiler or build daemon runs out of memory (e.g. "GC overhead limit exceeded"), fix the configuration instead of retrying: raise its heap explicitly in the project's build settings to fit the machine (e.g. the Kotlin daemon about a quarter of the RAM via `kotlin.daemon.jvmargs`, Gradle about a fifth via `org.gradle.jvmargs`) and note the reason there. Together they take at most about half of the RAM, leaving the rest for emulators and the OS; measure free memory before raising further, and stop idle daemons left over from older settings. `gradlew --stop` stops EVERY daemon on the machine, including other agents' running builds: only `project-lead` runs it, holding the build lock while no other build or test runs on this PC.
- **Two thirds of the machine, measured (owner rule):** everything our sessions start on this PC (builds and their daemons, emulators, test runs) together takes at most two thirds of the installed memory, whatever the machine has: the limit is computed from the measured total (24 GB gives 16, 32 GB about 21) and never written as a fixed number. Before starting a build, an emulator or another heavy job, the agent measures the installed memory and what such processes of every session already hold, adds what its own job may take (the heap its settings allow, the emulator's memory size), and starts only when the sum stays under the limit; otherwise it waits inside the same command, as for a busy lock, and reports the wait. Heap sizes and emulator memory are set to fit: the fractions of "Build memory" above are ceilings for one project alone, and with several projects or emulators at once each takes less. An agent stops only what it started itself (its own emulator, its own finished job); idle daemons of other sessions go to the lead, as above. When one job alone needs more than the limit, the lead tells the owner in one plain line what does not fit.

## Red Tests

- **A red test never rolls the app back:** before fixing a red test, decide which side is out of date by the latest approved state (the owner's approvals, CHANGELOG, approved pictures). If the app shows the newer approved behaviour, change only the test. App code changes only for a proven bug, and its visible effect goes to the owner as a picture first. A test-repair task snapshots the app sources before it starts and proves at the end that only test files changed (`pwsh -NoProfile -File ~/.claude/tools/source-snapshot.ps1 -Project <root> -Save <task>` / `-Compare <task>`); any app file in that list stops the task for the lead's review.
- **Green is never bought by removing what the app does (owner rule):** a compile error, lint error, warning or red test is repaired at its cause. The fix never deletes, comments out, empties, stubs, skips or switches off the code, screen, menu entry, text, setting, test or assertion the error sits in, and never puts an older version of a file back. When the cause cannot be repaired without removing something the user can see or do, the agent stops and lists it for `project-lead`, who decides and tells the owner what would go away (CLAUDE.md section 2). Before reporting, the agent reads the removed lines of its own diff and names in the report, for each app file it touched, what the removed lines did and what does that job now; the test counts before and after (run, passed, skipped: never fewer run or more skipped without the lead's decision); and which things the user can do in the touched files it tried again afterwards, and how. Whatever that reading or that trial shows to be gone or broken unasked, the agent puts back and repairs before it reports, and names in the report so that the reviewer checks that very spot. "Nothing is red" alone is not a report: the lead returns it. The reviewer of such a fix reads the removed lines first; anything the user could see or do that is gone, and that the brief did not ask to remove, is a blocker.
