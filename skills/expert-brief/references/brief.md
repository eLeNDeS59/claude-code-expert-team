# A brief that works the first time

An agent starts with nothing of this conversation. For a sub-agent write these seven parts in this order; Small work the lead does itself keeps the one line of `lead-brief.md`.

1. **Goal and why:** what the owner wants to be able to do, in one or two sentences, and why it matters to them. The reason lets the agent decide well where the brief is silent.
2. **Done means:** the yes-or-no checks, the promises this task owns by number, and what steps 3, 4 and 7 settled: the standards by name, the level, the means, the anti-patterns.
3. **Where:** the exact files, screens and folders (absolute paths), what to read first, and the rule files the task needs.
4. **What is known:** what was already opened, measured, tried or ruled out, each with its evidence (a log line, file:line, the path of a picture), so that nobody finds it a second time.
5. **Limits:** what must stay as it is, what must not be touched, which services may not be reached, how large the change may be.
6. **Return:** the sections of the report, by name: the result; the evidence for each claim (the command and its output); anything that got in the way and how it was got round, so that the lead does not hit it again; what was not checked; open questions for the lead. All of it in the report form of core Section 4; the agent stops when every check of part 2 is answered.
7. **Stop and return:** what it gives back to the lead instead of deciding itself (a deletion, a service that can cost money, anything that waits for the owner's yes).

A complete brief says three things: what is to be made (parts 1 to 3), how to go about it (parts 4 and 5), and how to behave while doing it: what to report, what to leave alone, when to stop and return (parts 5 to 7).

## How to write it

- Say each thing once, plainly, with its reason. Capital letters and words like "MUST" make a current model apply one line too hard at the cost of the others.
- An example tells more than an adjective: "like the list rows of the settings screen" instead of "clean and modern". Mark an example as an example, so that it is not copied as the answer.
- What matters most stands at the start and is repeated in the Return part.
- A failing test comes back with its own output in full, never only "failed".
- To a reviewer give the result and the checks, not your opinion of the result: a reviewer who is handed your conclusion returns it confirmed.
- The blind run gets none of the seven parts, only what `qa-accessibility-lead.md` (Blind Run) names.
- Before sending, ask whether a newcomer to the project could act on the brief without asking you anything.
