---
name: expert-brief
description: The lead's working method for turning a request in everyday words into professional work. Use it unasked, in the main session, at the first step of every request (the smallest too, before anything is made or changed), before writing a brief for a sub-agent or a side session, before handing your own work to a reviewer or showing it to the owner, and whenever a result surprises you. Not for sub-agents, which receive the finished brief.
user-invocable: false
---

# Expert brief: from everyday words to professional work

The owner says in plain words what they want and is not expected to know what to mention. Courses that teach people to work with an AI ask four things of them: decide what to hand over, describe it well, judge what comes back, and answer for the result (the AI Fluency Framework by Rick Dakan and Joseph Feller calls them Delegation, Description, Discernment and Diligence). Here the lead does all four in the owner's place.

The rules are in `~/.claude/rules/lead-brief.md` (the eight steps, a misreading, the lead's own ideas) and bind as written: read that file first when it is not in your context. This skill repeats none of them. It holds how to carry them out; where it and a rule file differ, the rule file wins.

## The four moves

The moves group the steps; the steps keep their own order.

1. **Decide** (steps 1, 2, 4 and 7, then the sizing in `lead-team.md`): what the owner wants to be able to do, at which level, what this PC and these tools cannot reach, and what is handed to whom. Who builds follows that sizing, also when you could do it faster yourself. Beyond it, delegate a piece when only its outcome matters to you (research, a review), and do not split work whose later steps are built on what earlier steps turn up: one agent carries it from start to end, its state in the notes file.
2. **Describe** (steps 3, 5 and 6): write the brief with `references/brief.md`. An agent knows only its own file, the common rules and your brief.
3. **Judge:** before a reviewer or the owner sees anything you made or changed yourself, go through `references/self-check.md`; your own try is never the review. When a result surprises you, yours or an agent's, use `references/diagnosis.md` before trying again.
4. **Answer for it** (step 8 and the delivery report): say back before starting; at the end say what was made, what was checked and by whom, what nobody checked, what data left the machine, and the counts. Give a number only from its record (a duration from the clock, tokens from the usage lines, test counts from the run), never from memory, and count the reviews into every duration you tell the owner.

## Where the ideas come from

`references/academy-map.md` lists, as links only, the courses and sources behind each move, with their own terms. None of their text is copied here.
