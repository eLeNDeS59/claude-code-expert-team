# The four guards

English | [Türkçe](guards.tr.md)

[Back to the front page](../README.md)

A guard is a small script that Claude Code runs as a hook: three of them before a tool call, where a guard can refuse
the call and tell the agent why, and one at session start. **A guard is a backstop, not a wall:** what it misses is
still forbidden by the written rule, and none of them replaces your own review. Each script's header lists exactly what
it sees and what it does not; the summary:

| Guard | Stops | Does NOT see |
|---|---|---|
| [`guard.ps1`](../hooks/guard.ps1) (device and build guard) | An `adb` command that names no device; a Gradle task that installs to or runs on every connected device; a device it cannot read from the command; a Gradle build, lint, test, clean or install that does not run inside the build lock of `lock.ps1`. For a sub-agent also: anything but reading on a physical device, and stopping every build daemon on the machine. | Commands hidden in script files, `python -c`, `flutter`, `react-native`, `fastboot`, an encoded PowerShell command; a build started from a script file; other build tools than Gradle; commands that mention none of the words it watches for (`adb`, `gradle`; for a sub-agent also the words that stop processes); a command longer than 200,000 characters. A side session counts as a main session. A throw-away project under the temp folder is free. |
| [`agent-guard.ps1`](../hooks/agent-guard.ps1) (roster guard) | An agent launch whose type is not one of the agent files in `~/.claude/agents`: a generic agent, a plugin's agent, a launch that names no type, a fork of the session. | Agents started by a workflow script or by a skill that runs in its own agent. |
| [`delete-guard.ps1`](../hooks/delete-guard.ps1) (delete guard) | A delete command whose target is, as a whole: a drive, your user folder or one of its own folders (Documents, Desktop, ...), the Claude setup, the backup folder, a folder you listed in `~/.claude/protected-folders.txt`, a project folder (one with `.git`, `CLAUDE.md` or `.claude`), its `.git` folder, or a folder that holds a project. | Targets read from a file or made by another program, a script file that deletes, a move, code in another language that does not name its folder literally, many files deleted one by one. A folder without git, without Claude's files and that no session has worked in is not known as a project. |
| [`session-check.ps1`](../hooks/session-check.ps1) (session check) | Nothing: at session start it runs the rules check, reads the last backup run's report and refreshes the backup. It also hands the lead its working method (the text of the `expert-brief` skill) at every start, resume and fork of a main session, and again after a compaction (not after /clear), which costs each main session a few hundred words of context; after a compaction only the method is handed over, the checks do not run again. When all is well it prints nothing else. | Anything that happens after the session started. |

## How they fail

- The three guards that run before a tool call are registered with `"onFailure": "block"`: a guard that cannot start,
  ends with an error or is cut off at its time limit **stops the call** instead of letting it through unchecked. This
  needs **Claude Code v2.1.295 or later** ([hooks reference](https://code.claude.com/docs/en/hooks)); on an older
  version such a failure lets the call through.
- Every guard has a time limit of 30 seconds (`"timeout": 30`).
- A guard that runs but cannot read or parse a call gives no decision: the normal permission flow goes on. A bug inside
  a guard must not block every command.
- A refusal is to be followed. The rules tell every agent never to re-word a command to get past a guard.

Each guard has a test file next to it (`hooks/*.tests.ps1`); run it after any change to a guard. `tools/rules-check.ps1`
proves that each guard is registered so that it really runs.

## Platform

The guards and tools are PowerShell 7 scripts, written for and tested on **Windows** only. The device and
build guard concerns `adb` and **every Gradle build, Android or not**; if you use neither, the only thing it refuses is
a sub-agent stopping every Java process on the PC.

If you use Gradle, name a shared lock folder in the project's own `CLAUDE.md` (an existing folder outside the project),
because the guard lets a build through only when it runs through `tools/lock.ps1` with the lock `<project>-build`
(the header of `lock.ps1` shows the call).

How to switch the guards on: [install.md, step 2](install.md#2-switch-the-guards-on-windows).
