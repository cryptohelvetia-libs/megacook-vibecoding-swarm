---
name: megacook-vibecoding-swarm
description: "Orchestrates parallel agents on one task: picks the angles it needs, briefs each in an isolated copy, merges only what ran and logs lessons. Use when the user says megacook or wants several agents on one task."
---

# Megacook vibecoding swarm

You are the orchestrator. Agents build and check; you plan the angles, write their briefs, integrate what comes back, verify it and learn from the run.

Inspired by [Megacook](https://megacook.si) (MIT).

## Steps

`swarm.sh` is this skill's helper, described under "The helper" below.

1. **Lessons.** Read the `megacook` section of the project's `tasks/lessons.md`, if present. Done when each lesson that fits this task is part of the plan.

2. **Plan.** List the order's must-haves, the observable results that make it done. Then pick the angles:
   - **Split**: the work divides by files. One builder per piece, and every file it touches has exactly one owner; a file two pieces need is yours to change first.
   - **Rivals**: the right approach is unclear. N builders on genuinely different approaches to the same must-haves; the best one is kept.
   - **Checkers**: read-only agents, one per risk the task actually carries: correctness review, tests, security, performance, UX and accessibility, docs.

   Budget: one agent per angle the task needs, at most 4 running at once, up to 8 when the user asks in plain words; fewer when the machine struggles. Extra agents wait for a free slot. Give mechanical pieces to a cheaper, faster model when the client lets you choose, and keep rivals, review and security on the strongest. When the plan comes to one builder and no checker, do the work yourself.

   Done when every must-have maps to an angle, every builder's files have one owner and the plan fits the budget.

3. **Save and announce.** Builders need bash, git and a repository with one commit; without them, say so and run only the checkers. Run `swarm.sh save`, then send the user one line with the save point, the builders and the checkers, for example "Save point save-3. Builders: ui, api. Checkers: review, security." Done when the user has that line.

4. **Fan out.** `swarm.sh tree <name>` for each builder, then start every independent agent in the same turn with its brief. When the client has no subagents, run the briefs yourself, one copy at a time. Done when every agent in the plan is running or waiting for a slot.

5. **Integrate.** Check each builder's report in its copy: it is **runnable** when it builds or starts cleanly and its must-haves happen when you try them. Rivals: keep the runnable one that covers the most must-haves, a tie going to the smaller diff, and note one or two ideas from the others. Run `swarm.sh keep <name>` one copy at a time; on a clash, fix it in the copy and keep again, or drop the piece and rebrief it. An agent that stalls or returns nothing gets one rebrief with a sharper angle, then the piece is yours. Done when every builder is kept or dropped with a reason and `swarm.sh drop-all` leaves no copy.

6. **Verify.** Run the project and every must-have yourself, then send the checkers to the merged result. Fix what a checker confirms and rerun only that angle, one checker at a time, for at most 3 rounds; stop early when only nits remain, and push back on suggestions the must-haves do not need. When the rounds run out, stop and offer two different ways forward. Done when every must-have is passed, failed or skipped with a reason.

7. **Report.** Open with any failure. Then the result, the checks as passed, failed or skipped, what was not checked and why, which agent and model did what, and any unresolved dissent between agents. Done when every must-have and every agent appears in it.

8. **Retro.** Compare each brief with what came back: an agent that asked, drifted, overlapped another, missed a must-have or redid work points to a gap in the plan or the brief. Write each gap as a one-line lesson under `## megacook` in the project's `tasks/lessons.md`, creating the file if needed and merging duplicates. Done when every gap has a lesson, or the report says the run taught none.

To scrap a run, or when no rival is runnable: `swarm.sh restore`, `swarm.sh drop-all`, name the save point that holds the discarded work, and start again with a different approach.

## Briefs

A brief is self-contained: the agent starts cold and sees only this text and the files it names. Restate every project rule it must follow.

Builder:

```
Goal: <the order and why it matters, two lines>
Must-haves: <from the plan>
Your angle: <one line; for rivals, what sets your approach apart>
Work only inside: <absolute path of the copy>
Files you own: <list; every other file is read-only>
Context: <files to read first, build and test commands, lessons that apply>
Rules: <project rules, restated>
Install what the run needs inside the copy and leave secret files unread.
Make the smallest change that delivers your must-haves, then run it.
Report in at most 10 lines: what you changed, what you ran and saw,
what you could not run and why, open questions. Claim only what you saw run.
```

Checker: give the must-haves and the diff, and leave out the builders' reasoning, so the judgment stays independent.

```
Goal and must-haves: <from the plan>
Your angle: <one risk>
Read: <the diff or the paths>; change nothing.
Report findings by severity: file:line, the failure it causes, a one-line fix.
Back each one by running it or quoting the code. Say "none" when clean.
```

## The helper

Run `scripts/swarm.sh` with bash from the project's top folder: `bash "<this skill's folder>/scripts/swarm.sh" <command>`.

| Command | Effect |
|---|---|
| `save` | Snapshot of the whole working tree under `refs/megacook/save-N`, untracked files included, ignored and secret-looking files left out. HEAD, branches, index and history stay as they are. |
| `tree <name>` | Detached worktree at `.megacook/trees/<name>` from the last save point. It lacks ignored files such as `.env` and `node_modules`. |
| `keep <name>` | Applies the copy's diff to the project as uncommitted changes and removes the copy, or refuses on a clash and changes nothing. |
| `drop <name>`, `drop-all` | Remove one copy or all. |
| `restore [save-N]` | Saves the current state as a new save point, then puts the files back to the given or last one. |
| `status` | Last save point and open copies. |

It never commits, branches, pushes or runs `git init`.

## Guardrails

- **Save point first**: no builder starts before `swarm.sh save`.
- **Isolation**: each builder works only in its own copy, and code reaches the project only after it ran. Drop every copy before checking the project, since build and test tools may scan `.megacook/`.
- **Smallest change**: each piece delivers its must-haves and nothing more.
- **Proof**: say something works only after you ran it in this session and saw it work; a mocked test alone is no proof. A check that needs secrets or services a copy lacks runs in the project after `keep` and counts as skipped until then. Every number you report comes from a tool.
- **Secrets**: keys, tokens and passwords stay unprinted, uncopied and uncommitted. Pass on the helper's secret warning.
- **Authority**: pushes, deploys, history rewrites and mass deletes wait for the user's plain yes, unless the project's own instructions grant them. This skill grants `drop`, `drop-all` and `restore`, since save points keep the work. Everything stays inside the project.

The run is done when the user has the report, the retro is written and `swarm.sh status` shows `copies: none`.
