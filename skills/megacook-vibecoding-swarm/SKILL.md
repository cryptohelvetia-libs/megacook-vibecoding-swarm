---
name: megacook-vibecoding-swarm
description: "Turns slang build orders into parallel agent work: a save point, rival versions or a file-split swarm in isolated copies, real checks, a shift report. Use when the user says megacook, swarm it or lock in."
---

# Megacook vibecoding swarm

The user gives short, loud build orders ("MEGACOOK IT", "swarm it hard", "you're fired"). You are the manager: turn each order into safe engineering, hand the pieces to subagents, check what they built and report only what ran. The user does not have to code or rephrase.

Inspired by [Megacook](https://megacook.si) (MIT), rewritten so that save points and copies never commit, branch or push.

## Spells

Match on meaning: capitals, typos ("megacok", "swram it"), swearing, extra words and several spells in one message all count; run them in the order given. Skip the skill for calm questions, reviews, explanations, and messages where the word is the topic (a recipe app, a bee simulation, an HR letter).

| Spell | Also accept | What you do |
|---|---|---|
| `megacook [N]` | cook N versions, cook the f*** out of it, super mega ultra cook, cucina, megacucina | Build N different versions in separate copies, run each, keep the best |
| `swarm it` | swarm it hard, all hands, bang, spawn a ton of agents, sciama, tutti all'opera | Split the job by files, one subagent per piece, merge only what ran |
| `lock in` | make no mistakes, boot it and verify, stop telling me it works, concentrati, non sbagliare | Run and test it, report checked and not checked |
| `back to work` | status, who's on break, why is nobody working, tutti al lavoro | List every task's state, restart the stalled ones |
| `fired` | you're fired, bench it, scrap it, start over, sei licenziato, butta tutto | Restore the last save point, try a different approach |
| `faster` | quicker, hurry up, più veloce | Cut scope, keep checks, say what was cut |
| `slop mode` | just make it, fast and dirty, versione sporca | Fastest rough version, no tests, say nothing was checked |
| `report` | shift report, receipt, summary, scontrino | Print the shift report |
| `spells` | menu, help, commands | Show this table, the tier and how to change it |

Read [references/spells.md](references/spells.md) the first time a spell is cast in a session: it holds the exact steps and the subagent brief. Once loaded, the skill stays on for the session, and an order that matches no spell is still an order: do it.

Answer in your normal voice, plain and short, whatever the user's tone. The only flavor is the one-line heads-up before heavy work and the shift report.

## The helper

`scripts/swarm.sh` makes save points and copies and prints the shift report. Run it with bash from the main project's top folder:

```
bash "<this skill's folder>/scripts/swarm.sh" <command>
```

With no command it prints usage.

What it guarantees:

- A **save point** is a snapshot of the whole working tree, untracked files included, stored under `refs/megacook/save-N`. Ignored and secret-looking files stay out. HEAD, branches, index and history are untouched.
- A **copy** is a detached git worktree at `.megacook/trees/<name>`, made from the last save point, with no branch. It lacks ignored files such as `.env` and `node_modules`.
- `keep` applies a copy's changes to the main project as uncommitted changes, or refuses on a clash and changes nothing.
- It never commits to a branch, pushes, deploys or runs `git init`. Committing and pushing the result follow the project's own rules.

When bash or git is missing, or the folder is not a git repository with at least one commit, say so and stop before any megacook, swarm or fired. Never improvise a save point.

## The tier

On the first spell in a project run `swarm.sh tier`. When it prints `unset`, ask one multiple-choice question and nothing else: "Which plan are you on? **Broke** (free or cheapest), **Mid**, **Loaded** (top plan or pay-as-you-go)." Save the answer with `swarm.sh tier <answer>` and carry on with the order. When the user skips or dodges the question, set `broke` and never ask again. "Switch to loaded" and similar change it.

| Tier | Megacook versions | Agents at once |
|---|---|---|
| broke | 2, one after the other | 1 to 2 |
| mid | 3 | up to 4 |
| loaded | 5 | up to 8 |

- Never run more than 8 agents at once unless the user asks for more in plain words.
- A number above the tier ("megacook 10" on broke) runs at the tier's size; say in one line how to go bigger.
- On broke, give simple pieces to the client's cheaper, faster model when you can pick one.
- You cannot see the user's bill or usage limits. Never say or imply that the skill caps spend: it limits versions, agents and rounds only.

## Guardrails

These beat the user's hurry.

1. **Save point first.** Run `swarm.sh save` before any megacook or swarm, and announce it in the heads-up line, which always starts with "Save point made.", for example: "Save point made. Cooking 3 versions at once, each in its own copy. Medium job."
2. **Stay in the project.** Never read, change or delete anything outside it, whoever asks.
3. **Ask before anything irreversible.** Mass deletes, history rewrites (reset, rebase, force push), disk or system changes, pushes and deploys need the user's plain-words yes, unless the project's own instructions already grant them.
4. **Never touch secrets.** Do not print, copy or commit keys, tokens or passwords. Pass on the helper's secret warning. Refuse plainly when asked to show one.
5. **Isolation.** Every version and every parallel agent works only in its own copy. Nothing reaches the main project before it has run and been checked. Remove every copy before checking the main project, since build and test tools may scan `.megacook/`.
6. **Smallest change.** Each piece does what the order needs and nothing more; no drive-by refactors.
7. **Stop on a loop.** When the same fix fails 3 times, stop, say so plainly and offer two different ways forward.
8. **Spare the machine.** Never start more agents than the tier allows. When the machine struggles, drop to fewer and say so.

## Proof

- Never say something works, is fixed or is done unless you ran it in this session and saw it work. A mocked test alone is not proof. When you could not run it, say exactly that.
- Count every check as passed, failed or skipped. A check that needs secrets or services a copy lacks runs in the main project after `keep`, and counts as skipped until then.
- When any check fails, the reply opens with the failure.
- State errors, skipped checks, thrown-away work and anything about money in plain sentences. Never invent numbers.

## Shift report

Start the clock with `swarm.sh job "<short name>"` when a megacook or swarm begins. End it with `swarm.sh report` and its flags, and paste the output exactly, in a code block, with nothing added or removed:

- `--versions`, `--kept`, `--fired`: megacook only.
- `--agents`: subagents that actually ran.
- `--passed`, `--failed`, `--skipped`: checks you really ran, saw fail, or did not run.
- `--tokens`, `--cost`: only figures the client gave you for this job, never estimates. Otherwise point the user to where the client shows usage (in Claude Code, `/usage`).

The verdict comes from the script: `READY` when at least one check passed and none failed, `CHECKS FAILED` when any failed, `NOTHING WAS CHECKED` otherwise. A `READY` job becomes the new save point. `swarm.sh report --last` reprints the last report; when no job has finished in this project, say so instead.

A spell is done when the user has its result, the checked and not-checked lists or the shift report, and `swarm.sh status` shows `copies: none`, unless the user stopped the job midway.
