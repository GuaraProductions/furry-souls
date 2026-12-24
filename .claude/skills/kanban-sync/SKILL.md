---
name: kanban-sync
description: Keep the project kanban in step with the work while you do it - find the card, move it to Em andamento, add progress and blocker notes, record test results, move it to Em revisão, and register bugs you notice on the way. Use this whenever you start to implement, fix, refactor or finish anything in this game's code, scenes or assets, including "implement the grappling hook", "fix this freeze", "continue the plan", "commit this", "open the PR", "arruma isso", even if the user does not mention the board. Also use it when you find a defect unrelated to the current task.
---

# Keep the board true

The user wants to see the real state of each feature without asking. A card that says
"Em andamento" for finished work is worse than no card, so update at the moments below,
not all at the end.

All commands: `python .claude/skills/kanban/scripts/kanban.py ...` (see the `kanban`
skill for syntax and card templates).

```
start ──► find card ──► Em andamento ──► notes ──► tests + lint ──► Em revisão ──► merge ──► Concluído
              │                            │
              └─ none: create it           └─ other bug found: new card in Backlog
```

## At the start

1. `find "<subject>"` and `list --coluna "Em andamento"`.
2. Card exists: `show N`. Its Gherkin scenarios are the definition of done. If the
   request differs from the card, say so and `update` the card to match the decision.
3. No card: for work larger than a small edit, create one (the `kanban` skill) with
   `--coluna Pronto`. Skip the card for typos, one-line tweaks and pure questions.
4. `move N "Em andamento"`.

## During the work

Add a `note` only for something a future session needs: a finished part, a decision that
changes the scope, or a blocker. Do not log each edit; git has that.

A bug outside the current task: run `find`, then create a `bug` card in `Backlog` with
what you observed, and continue your task. Tell the user the number in the final reply.
Do not fix it unless the user asks.

## At the end

1. Run the related tests and the linter (see `CLAUDE.md`).
2. Add `note N --tipo verificacao` with the real result: which tests, pass count, lint
   result, and each scenario that you did not verify.
3. Tests pass and scenarios are met: `move N "Em revisão"`. If not, leave the card in
   `Em andamento` and add a `progresso` or `bloqueio` note.

## Git

| Event | Action |
|---|---|
| New branch | `tipo/N-resumo`, for example `bug/12-turno-travado` |
| Commit | End the subject with `(#N)` |
| Pull request | Put `Closes #N` in the description. The merge closes the issue |
| Merged, or user confirms it is done | `move N "Concluído" --confirmado` |

Commit, push and open a pull request only when the user asks. Moving a card does not
give that permission.

## If the board is not reachable

No login, no network, or no `project_number`: continue the coding task. Say once, at the
end, which card changes are still pending.
