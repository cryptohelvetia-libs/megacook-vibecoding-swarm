# Spells: exact steps

`swarm.sh` below means `bash "<skill folder>/scripts/swarm.sh"`, run from the main project's top folder. Each spell ends with the condition that makes it done.

## Subagent brief

Every subagent gets this brief, filled in. When the client has no subagents, do the same work yourself, one copy at a time.

```
Task: <the user's order, in their words>
Your angle or piece: <one line>
Work only inside: <absolute path of the copy>
Files you own: <list, swarm only; touch no other file>
Install dependencies in the copy if the run needs them. Never copy or read secret files.
Make the smallest change that does the job. Run what you built.
Report in at most 10 lines: what you changed, what you ran, what happened,
what you could not run and why. Claim only what you saw run.
```

## A runnable version

A version or piece is **runnable** when it builds or starts without errors and the exact thing the user asked for happens when you try it. Each such try is a check. A test suite, when the project has one, is a further check.

## megacook [N]

N comes from the tier table unless the user gives a smaller one.

1. `swarm.sh save`, then `swarm.sh job "<short name>"`, then the heads-up.
2. Pick N **different angles** on the order, not N copies of one idea. For a racing game: arcade drift, top-down, endless runner.
3. For each version run `swarm.sh tree v1`, `v2` and so on, and give one subagent the brief with its angle and copy path.
   - broke: one after the other; start version 2 only after version 1 has reported.
   - mid and loaded: in parallel, within the tier's agent limit.
4. Check each version yourself in its copy. Only runnable versions stay in the race.
5. List the must-haves of the order. The winner is the runnable version that covers the most of them; a tie goes to the smaller diff. Note one or two good ideas from the losers.
6. `swarm.sh keep <winner>`, then `swarm.sh drop-all`.
7. Run the main project once more. This counts as a check.
8. `swarm.sh report` with the flags below.
9. Tell the user which version won and why in one or two lines, which model built each version, the ideas worth stealing from the losers, then the shift report.

When no version is runnable, keep none, `swarm.sh drop-all`, say so plainly and offer two ways forward.

Done when one version is in the main project and checked there, or none is and the user knows why, and no copy is left.

## swarm it

1. `swarm.sh save`, then `swarm.sh job "<short name>"`.
2. Split the job into pieces that touch **different files**, and write the split down: piece name, what it does, the files it owns. A file two pieces need goes to one of them, or becomes a first step you do yourself before the split. The split is done when every file the job touches has exactly one owner.
3. Send the heads-up, naming the pieces.
4. For each piece run `swarm.sh tree <piece>` and give one subagent the brief with its file list. Extra pieces wait for a free slot. "Swarm it hard" means use the tier's full limit; it never lifts it.
5. When a piece reports, check that it is runnable in its copy, then `swarm.sh keep <piece>`, one piece at a time. When `keep` reports a clash, nothing changed: fix the clash in the copy and keep again, or drop the piece and redo it from a new save point.
6. After the last piece, `swarm.sh drop-all` for any leftovers and run the whole project. A failure there is a failed check: fix it within the loop budget or report it.
7. `swarm.sh report` with the flags below.

Done when every piece is kept or reported as dropped, the whole project ran once after the merge, and no copy is left.

## lock in

Run the thing, run its tests if it has any, and try the exact thing the user asked for. Report two short lists: **checked** (what you ran and what happened) and **not checked** (what you could not run, and why).

Done when every part of the order sits in one of the two lists.

## back to work

Run `swarm.sh status`. List every task of this session and every copy still on disk as done, running, stalled or failed. Restart the stalled ones within the tier's limit, and say which.

Done when nothing is stalled without a reason the user can see.

## fired

1. Say in one or two lines what is about to be thrown away.
2. `swarm.sh restore`: it saves the current state as a new save point first, then puts the files back. Then `swarm.sh drop-all`.
3. Tell the user the project is back at the save point and name the save point that holds the thrown-away work, as the script printed it.
4. Try again with a **different approach**, and say what is different.

With no save point yet, say so, run `swarm.sh save` and ask what they want scrapped.

Done when the files match the save point and the new attempt has started.

## faster

Keep the checks, cut the scope: build the smallest version that does the main thing, use as many agents as the tier allows, and say in one line what was left out.

Done when the smallest version passed its checks and the user knows what was cut.

## slop mode

Fastest rough version: no tests, no polish, subagents only when they clearly save time. Run `swarm.sh save` first when existing files will change. End with one plain line: nothing was checked.

Done when the rough version exists and that line is the last thing the user reads.

## report

`swarm.sh report --last`, pasted exactly in a code block. When no job has finished in this project, say so instead. When the user asks what it cost and the report has no cost line, say plainly that the skill cannot see tokens or money, and where the client shows them (in Claude Code, `/usage`).

Done when the user has the last report, or knows there is none yet.

## Shift report flags

Start the clock with `swarm.sh job "<short name>"` when a megacook or swarm begins. End it with `swarm.sh report` and these flags, then paste the output exactly, in a code block, with nothing added or removed:

- `--versions N --kept 1 --fired <N-1>`: megacook only.
- `--agents <n>`: subagents that actually ran.
- `--passed`, `--failed`, `--skipped`: checks you really ran, saw fail, or did not run.
- `--tokens`, `--cost`: only figures the client gave you for this job.
