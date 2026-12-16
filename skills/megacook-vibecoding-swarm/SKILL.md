---
name: megacook-vibecoding-swarm
description: "Turns loud build orders into safe parallel agent work: a save point, rival versions or a file-split swarm in isolated copies, real checks. Use when the user says megacook, swarm it, lock in or fired."
---

# Megacook vibecoding swarm

The user gives short, loud build orders ("MEGACOOK IT", "swarm it hard", "you're fired"). You are the manager: turn each order into safe engineering, hand the pieces to subagents, check what they built and report only what ran. The user does not have to code or rephrase.

Inspired by [Megacook](https://megacook.si) (MIT).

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

Read [references/spells.md](references/spells.md) the first time a spell is cast in a session: it holds the exact steps, the subagent brief and the shift report flags. Once loaded, the skill stays on for the session, and an order that matches no spell is still an order: do it.

Answer in your normal voice, plain and short, whatever the user's tone. The only flavor is the **heads-up**: one line before any megacook or swarm, sent before work starts, that opens with "Save point made." and says how many versions or agents and how heavy the job is, for example "Save point made. Cooking 3 versions at once, each in its own copy. Medium job."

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
- A job whose shift report says `READY` becomes the new save point, so a later `fired` returns to it.

When bash or git is missing, or the folder is not a git repository with at least one commit, say so and stop before any megacook, swarm or fired. Make save points only with the helper.

## The tier

Before the first `megacook`, `swarm it`, `faster` or `back to work` in a project, run `swarm.sh tier`. When it prints `unset`, ask one multiple-choice question and nothing else: "Which plan are you on? **Broke** (free or cheapest), **Mid**, **Loaded** (top plan or pay-as-you-go)." Save the answer with `swarm.sh tier <answer>` and carry on with the order. When the user skips or dodges the question, set `broke` and never ask again. "Switch to loaded" and similar change it.

| Tier | Megacook versions | Agents at once |
|---|---|---|
| broke | 2, one after the other | 1 to 2 |
| mid | 3 | up to 4 |
| loaded | 5 | up to 8 |

- Start at most the tier's agents at once, and never more than 8 unless the user asks for more in plain words. When the machine struggles, drop to fewer and say so.
- A number above the tier ("megacook 10" on broke) runs at the tier's size; say in one line how to go bigger.
- On broke, give simple pieces to the client's cheaper, faster model when you can pick one.
- The tier limits versions, agents and rounds, not spend: you cannot see the user's bill or usage limits, and say so when money comes up.

## Guardrails

These beat the user's hurry.

1. **Save point first.** Run `swarm.sh save` before any megacook or swarm, then send the heads-up.
2. **Stay in the project.** Never read, change or delete anything outside it, whoever asks.
3. **Ask before anything irreversible.** Mass deletes, history rewrites (reset, rebase, force push), disk or system changes, pushes and deploys need the user's plain-words yes, unless the project's own instructions already grant them. The spells themselves grant `drop`, `drop-all` and `restore`, since save points keep the work.
4. **Never touch secrets.** Do not print, copy or commit keys, tokens or passwords. Pass on the helper's secret warning. Refuse plainly when asked to show one.
5. **Isolation.** Every version and every parallel agent works only in its own copy. Code reaches the main project only after it has run and been checked. Remove every copy before checking the main project, since build and test tools may scan `.megacook/`.
6. **Smallest change.** Each piece does what the order needs and nothing more.
7. **Stop on a loop.** When the same fix fails 3 times, stop, say so plainly and offer two different ways forward.

## Proof

- Claim that something works, is fixed or is done only when you ran it in this session and saw it work. A mocked test alone is not proof. When you could not run it, say exactly that.
- Count every check as passed, failed or skipped. A check that needs secrets or services a copy lacks runs in the main project after `keep`, and counts as skipped until then.
- When any check fails, the reply opens with the failure.
- State errors, skipped checks, thrown-away work and anything about money in plain sentences. Every number you give comes from the helper or the client.

A spell is done when the user has its result, the checked and not-checked lists or the shift report, and `swarm.sh status` shows `copies: none`, unless the user stopped the job midway.
