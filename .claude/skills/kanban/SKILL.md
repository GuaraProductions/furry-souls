---
name: kanban
description: Read, create and update the project kanban (GitHub Issues + Projects v2, through gh) with cards written in the project's pt-BR syntax - user stories with Gherkin criteria, bug reports, features. Use this whenever the user wants to register a bug, write a user story, turn an idea or a docs/ spec into cards, change or move a card, prioritise, or asks what is pending, in progress, blocked or how far a feature is - in English or Portuguese ("anota esse bug", "cria uma história", "como está o gancho?", "add this to the board"), even if they never say "kanban" or "issue". For moving cards while you implement something, use kanban-sync.
---

# Project kanban

The board is the record of what this project still has to do. All access goes through
`scripts/kanban.py` (run from the repo root). Do not call `gh issue` or `gh project`
to write: the script applies the syntax, the column rules and a secret check, and a
hand-made card skips all three.

```
python .claude/skills/kanban/scripts/kanban.py <command>
```

## Board model

```
tipo:funcionalidade            progress = closed sub-issues
├── tipo:historia
└── tipo:bug

Backlog → Pronto → Em andamento → Em revisão → Concluído
```

| Data | Stored as |
|---|---|
| Column | Project field `Status` |
| Priority `P0`–`P3` | Project field `Prioridade` |
| Type, area | Labels `tipo:*`, `area:*` (areas are listed in `config.json`) |
| Blocked | Label `bloqueado` plus a `bloqueio` note |

## Commands

| Command | Use |
|---|---|
| `list [--coluna C] [--area A] [--tipo T]` | Board by column |
| `progress` | Progress bar per feature |
| `show N` | One card with comments and sub-issues |
| `find "texto"` | Similar cards, open or closed |
| `check --tipo T --titulo "..." --body-file F` | Validate without publishing |
| `new --tipo T --titulo "..." --area A --body-file F [--prio P1] [--parent N] [--coluna Pronto]` | Create |
| `update N [--titulo] [--body-file F] [--prio] [--area]` | Change |
| `move N "Em andamento"` | Change column (`Concluído` needs `--confirmado`) |
| `note N --tipo progresso --text "..."` | Comment (`decisao`, `verificacao`, `bloqueio`, `desbloqueio`) |
| `setup` | Create the board, columns, fields and labels. Safe to repeat |

If `config.json` has no `project_number`, run `setup` first. It creates a board in the
GitHub organization, so tell the user before you run it. On an auth or scope error,
ask the user to type `! gh auth login -s project,read:org`.

## Write a card

1. Read `references/sintaxe.md`. It has the templates for each type.
2. Run `find` with the main words. If a card already covers the subject, `update` it
   or add a `note`. Two cards for one problem split its history.
3. Collect facts before you write. For a bug, read the code and the newest file in
   `logs/`. For a feature, read the matching spec in `docs/` or `docs/plans/`.
4. Write the body to a file in the scratchpad, not in the repository.
5. Run `new`. If it rejects the card, fix the content. Do not fill a section with
   invented text to make the validator pass; ask the user for the missing fact.
6. Reply with the number, column, priority and link.

Chat logs hold viewer names, and a private repository can become public. Remove tokens,
OAuth values and viewer names from evidence.

## Choose column and priority

- `Backlog` is the default. Use `Pronto` only when the criteria are complete and the
  user wants this work soon.
- Use the priority table in `references/sintaxe.md`. If the user gave no hint, use `P2`.

## Several cards at once

To turn a spec into cards, first show a table (type, title, area, priority) and let the
user cut or change rows. Then create the `funcionalidade` card, and each story with
`--parent`. Cards are cheap to create and tedious to clean up.

A spec that says "not yet implemented" can be out of date. Check the code before you
put a card in `Backlog` for work that already exists.
