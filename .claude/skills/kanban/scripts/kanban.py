#!/usr/bin/env python3
"""Single entry point between Claude and the GitHub kanban (issues + Projects v2).

Every write goes through here so that the card syntax, the column rules and the
secret check apply the same way each time. Standard library only.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import unicodedata
from pathlib import Path

CONFIG_PATH = Path(os.environ.get("KANBAN_CONFIG", Path(__file__).resolve().parent.parent / "config.json"))

COLUMNS = [
    ("Backlog", "GRAY", "Registrado, ainda sem refinamento"),
    ("Pronto", "BLUE", "Sintaxe completa, pode começar"),
    ("Em andamento", "YELLOW", "Alguém está trabalhando"),
    ("Em revisão", "PURPLE", "Feito, espera revisão ou merge"),
    ("Concluído", "GREEN", "Verificado e integrado"),
]
COLUMN_NAMES = [column[0] for column in COLUMNS]
PRIORITIES = ["P0", "P1", "P2", "P3"]
TYPES = {
    "historia": ("tipo:historia", "1D76DB", "História de usuário"),
    "bug": ("tipo:bug", "D73A4A", "Defeito"),
    "funcionalidade": ("tipo:funcionalidade", "5319E7", "Funcionalidade que agrupa histórias"),
}
BLOCKED_LABEL = "bloqueado"
NOTE_KINDS = {
    "progresso": "Progresso",
    "decisao": "Decisão",
    "verificacao": "Verificação",
    "bloqueio": "Bloqueio",
    "desbloqueio": "Desbloqueio",
}
REQUIRED_SECTIONS = {
    "historia": ["História", "Critérios de aceitação"],
    "bug": ["Resumo", "Passos para reproduzir", "Resultado esperado", "Resultado atual",
            "Critérios de aceitação", "Evidências"],
    "funcionalidade": ["Objetivo", "Critérios de sucesso"],
}
SECRET_PATTERNS = [
    r"oauth:[a-z0-9]{10,}",
    r"gh[pousr]_[A-Za-z0-9]{20,}",
    r"github_pat_[A-Za-z0-9_]{20,}",
    r"(?i)(access_token|refresh_token|client_secret|authorization)\s*[=:]\s*[\"']?(bearer\s+)?[A-Za-z0-9_\-]{12,}",
]
WIP_LIMIT = 2
MAX_TITLE = 70


class KanbanError(Exception):
    pass


# region gh

def load_config() -> dict:
    return json.loads(CONFIG_PATH.read_text(encoding="utf-8"))


def gh(*args: str, stdin: str | None = None) -> str:
    binary = os.environ.get("KANBAN_GH", "gh")
    command = [sys.executable, binary] if binary.endswith(".py") else [binary]
    result = subprocess.run(command + list(args), input=stdin, capture_output=True, text=True, encoding="utf-8")
    if result.returncode != 0:
        hint = ""
        if "auth" in result.stderr.lower() or "scope" in result.stderr.lower():
            hint = "\nThe user must run: gh auth login -s project,read:org (or gh auth refresh -s project,read:org)"
        raise KanbanError(f"gh {' '.join(args[:3])} failed: {result.stderr.strip()}{hint}")
    return result.stdout


def gh_json(*args: str):
    return json.loads(gh(*args) or "null")


def gh_body(body: str, *args: str) -> str:
    """Pass multi-line text through a file so no shell quoting can damage it."""
    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as handle:
        handle.write(body)
    try:
        return gh(*args, "--body-file", handle.name)
    finally:
        os.unlink(handle.name)


def project_number(config: dict) -> str:
    if not config.get("project_number"):
        raise KanbanError("No project in config.json. Run: kanban.py setup")
    return str(config["project_number"])


def issue_url(config: dict, number: int) -> str:
    return f"https://github.com/{config['repo']}/issues/{number}"


def view_issue(config: dict, number: int, fields: str = "number,title,body,state,labels,url") -> dict:
    return gh_json("issue", "view", str(number), "-R", config["repo"], "--json", fields)


def set_field(config: dict, number: int, field: str, value: str) -> None:
    gh("project", "item-edit", project_number(config), "--owner", config["owner"],
       "--url", issue_url(config, number), "--field", field, "--value", value)


def add_to_board(config: dict, url: str) -> None:
    """The board workflow 'Auto-add sub-issues' can add a card before we do."""
    try:
        gh("project", "item-add", project_number(config), "--owner", config["owner"], "--url", url)
    except KanbanError as error:
        if "already exists" not in str(error):
            raise


def board_items(config: dict) -> list[dict]:
    data = gh_json("project", "item-list", project_number(config), "--owner", config["owner"],
                   "--format", "json", "-L", "500")
    return [item for item in data.get("items", []) if item.get("content", {}).get("number")]

# endregion

# region syntax

def sections(body: str) -> dict[str, str]:
    found: dict[str, str] = {}
    current = None
    for line in body.splitlines():
        heading = re.match(r"^##\s+(.+?)\s*$", line)
        if heading:
            current = heading.group(1)
            found[current] = ""
        elif current:
            found[current] += line + "\n"
    return {name: text.strip() for name, text in found.items()}


def scenario_errors(text: str) -> list[str]:
    blocks = re.split(r"(?m)^\s*Cenário:", text)[1:]
    if not blocks:
        return ["'Critérios de aceitação' needs at least one 'Cenário: <nome>'."]
    errors = []
    for index, block in enumerate(blocks, 1):
        missing = [word for word in ("Dado", "Quando", "Então")
                   if not re.search(rf"(?m)^\s*{word}\b\s+\S", block)]
        if missing:
            errors.append(f"Cenário {index} is missing: {', '.join(missing)}.")
    return errors


def secret_errors(text: str) -> list[str]:
    if any(re.search(pattern, text) for pattern in SECRET_PATTERNS):
        return ["The text looks like it holds a token or secret. Remove it before you publish."]
    return []


def validate(kind: str, title: str, body: str) -> list[str]:
    errors = secret_errors(title + "\n" + body)
    if not title.strip():
        errors.append("The title is empty.")
    if len(title) > MAX_TITLE:
        errors.append(f"The title has {len(title)} characters. The limit is {MAX_TITLE}.")
    if re.search(r"<[^<>\n]*>", re.sub(r"`[^`\n]*`|<!--.*?-->", "", body, flags=re.S)):
        errors.append("The body still has a <placeholder> from the template.")

    found = sections(body)
    for name in REQUIRED_SECTIONS[kind]:
        if not found.get(name):
            errors.append(f"Section '## {name}' is missing or empty.")

    if kind == "historia" and found.get("História"):
        if not re.search(r"Como\s+\S.*?,\s*quero\s+\S.*?,\s*para\s+\S", found["História"], re.S):
            errors.append("'História' must follow: Como <papel>, quero <objetivo>, para <benefício>.")
    if kind == "bug" and found.get("Passos para reproduzir"):
        if not re.search(r"(?m)^\s*1\.\s+\S", found["Passos para reproduzir"]):
            errors.append("'Passos para reproduzir' must be a numbered list.")
    if kind in ("historia", "bug") and found.get("Critérios de aceitação"):
        errors += scenario_errors(found["Critérios de aceitação"])
    if kind == "funcionalidade" and found.get("Critérios de sucesso"):
        if not re.search(r"(?m)^\s*- \[[ xX]\]\s+\S", found["Critérios de sucesso"]):
            errors.append("'Critérios de sucesso' must be a checklist: - [ ] item")
    return errors


def require_valid(kind: str, title: str, body: str) -> None:
    errors = validate(kind, title, body)
    if errors:
        raise KanbanError("Card rejected:\n- " + "\n- ".join(errors))


def words(text: str) -> set[str]:
    plain = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower()
    return {word for word in re.findall(r"[a-z0-9_]{3,}", plain)} - {"nao", "que", "com", "para", "uma", "quando"}


def similar_issues(config: dict, text: str) -> list[dict]:
    wanted = words(text)
    issues = gh_json("issue", "list", "-R", config["repo"], "--state", "all", "--limit", "500",
                     "--json", "number,title,state")
    matches = []
    for issue in issues:
        have = words(issue["title"])
        overlap = len(wanted & have) / max(1, min(len(wanted), len(have)))
        if overlap >= 0.6 and len(wanted & have) >= 2:
            matches.append(issue)
    return matches

# endregion

# region commands

def cmd_check(config: dict, args) -> None:
    require_valid(args.tipo, args.titulo, Path(args.body_file).read_text(encoding="utf-8"))
    print("OK: the card follows the syntax.")


def cmd_new(config: dict, args) -> None:
    body = Path(args.body_file).read_text(encoding="utf-8")
    require_valid(args.tipo, args.titulo, body)
    if args.area not in config["areas"]:
        raise KanbanError(f"Unknown area '{args.area}'. Use one of: {', '.join(config['areas'])}")
    if args.coluna not in ("Backlog", "Pronto"):
        raise KanbanError("A new card starts in Backlog or Pronto.")
    project_number(config)  # fail before the issue exists

    if not args.force:
        matches = similar_issues(config, args.titulo)
        if matches:
            lines = [f"  #{m['number']} [{m['state']}] {m['title']}" for m in matches]
            raise KanbanError("Possible duplicates. Read them, then update one or repeat with --force:\n"
                              + "\n".join(lines))

    command = ["issue", "create", "-R", config["repo"], "--title", args.titulo,
               "--label", TYPES[args.tipo][0], "--label", f"area:{args.area}"]
    if args.parent:
        command += ["--parent", str(args.parent)]
    url = gh_body(body, *command).strip().splitlines()[-1]
    number = int(url.rsplit("/", 1)[-1])

    # The issue exists now. A board failure must not lead to a second issue on retry.
    try:
        add_to_board(config, url)
        set_field(config, number, "Status", args.coluna)
        set_field(config, number, "Prioridade", args.prio)
    except KanbanError as error:
        raise KanbanError(f"Issue #{number} was created ({url}) but the board step failed. "
                          f"Do not create it again. Run: kanban.py move {number} {args.coluna}\n{error}")
    print(f"#{number} {args.coluna} {args.prio} {url}")


def card_kind(issue: dict) -> str | None:
    names = {label["name"] for label in issue.get("labels", [])}
    return next((kind for kind, data in TYPES.items() if data[0] in names), None)


def cmd_update(config: dict, args) -> None:
    issue = view_issue(config, args.number)
    edit = ["issue", "edit", str(args.number), "-R", config["repo"]]
    title = args.titulo or issue["title"]
    if args.body_file:
        body = Path(args.body_file).read_text(encoding="utf-8")
        kind = card_kind(issue)
        if kind:
            require_valid(kind, title, body)
        gh_body(body, *edit, "--title", title)
    elif args.titulo:
        gh(*edit, "--title", title)
    if args.area:
        if args.area not in config["areas"]:
            raise KanbanError(f"Unknown area '{args.area}'.")
        old = [l["name"] for l in issue["labels"] if l["name"].startswith("area:")]
        flags = [flag for name in old if name != f"area:{args.area}" for flag in ("--remove-label", name)]
        gh(*edit, "--add-label", f"area:{args.area}", *flags)
    if args.prio:
        set_field(config, args.number, "Prioridade", args.prio)
    print(f"#{args.number} updated.")


def cmd_move(config: dict, args) -> None:
    column = args.column
    if column not in COLUMN_NAMES:
        raise KanbanError(f"Unknown column. Use one of: {', '.join(COLUMN_NAMES)}")
    issue = view_issue(config, args.number)
    kind = card_kind(issue)
    if column == "Concluído" and not args.confirmado:
        raise KanbanError("'Concluído' needs --confirmado: the work is merged, or the user said it is done.")
    if column in ("Pronto", "Em andamento") and kind:
        require_valid(kind, issue["title"], issue.get("body") or "")

    add_to_board(config, issue["url"])
    set_field(config, args.number, "Status", column)
    if column == "Concluído" and issue["state"] == "OPEN":
        gh("issue", "close", str(args.number), "-R", config["repo"])
    elif column != "Concluído" and issue["state"] == "CLOSED":
        gh("issue", "reopen", str(args.number), "-R", config["repo"])
    print(f"#{args.number} -> {column}")

    if column == "Em andamento":
        active = [i for i in board_items(config) if i.get("status") == column]
        if len(active) > WIP_LIMIT:
            numbers = ", ".join(f"#{i['content']['number']}" for i in active)
            print(f"WARNING: {len(active)} cards are in progress ({numbers}). The limit is {WIP_LIMIT}.")


def cmd_note(config: dict, args) -> None:
    text = f"**{NOTE_KINDS[args.tipo]}:** {args.text.strip()}"
    errors = secret_errors(text)
    if errors:
        raise KanbanError(errors[0])
    gh_body(text, "issue", "comment", str(args.number), "-R", config["repo"])
    if args.tipo in ("bloqueio", "desbloqueio"):
        flag = "--add-label" if args.tipo == "bloqueio" else "--remove-label"
        gh("issue", "edit", str(args.number), "-R", config["repo"], flag, BLOCKED_LABEL)
    print(f"#{args.number} note added.")


def cmd_show(config: dict, args) -> None:
    issue = view_issue(config, args.number,
                       "number,title,body,state,labels,url,comments,parent,subIssues,subIssuesSummary")
    print(json.dumps(issue, ensure_ascii=False, indent=2))


def label_names(item: dict) -> list[str]:
    return [l["name"] if isinstance(l, dict) else l for l in item.get("labels") or []]


def cmd_list(config: dict, args) -> None:
    items = board_items(config)
    for column in COLUMN_NAMES:
        if args.coluna and column != args.coluna:
            continue
        rows = []
        for item in sorted(items, key=lambda i: (i.get("prioridade") or "P9", i["content"]["number"])):
            names = label_names(item)
            if item.get("status") != column:
                continue
            if args.area and f"area:{args.area}" not in names:
                continue
            if args.tipo and TYPES[args.tipo][0] not in names:
                continue
            tags = " ".join(n for n in names if n.startswith(("tipo:", "area:")) or n == BLOCKED_LABEL)
            rows.append(f"  #{item['content']['number']:<4} {item.get('prioridade') or '--'} "
                        f"{item['content'].get('title') or item.get('title')}  [{tags}]")
        print(f"{column} ({len(rows)})")
        print("\n".join(rows)) if rows else None


def cmd_progress(config: dict, args) -> None:
    features = gh_json("issue", "list", "-R", config["repo"], "--state", "all", "--limit", "200",
                       "--label", TYPES["funcionalidade"][0], "--json", "number,title,state,subIssuesSummary")
    if not features:
        print("No card with tipo:funcionalidade.")
        return
    for feature in features:
        summary = feature.get("subIssuesSummary") or {}
        total, done = summary.get("total", 0), summary.get("completed", 0)
        filled = round(10 * done / total) if total else 0
        print(f"#{feature['number']:<4} {'█' * filled}{'░' * (10 - filled)} {done}/{total}  {feature['title']}")


def cmd_find(config: dict, args) -> None:
    matches = similar_issues(config, args.text)
    for match in matches:
        print(f"#{match['number']} [{match['state']}] {match['title']}")
    if not matches:
        print("No similar card.")

# endregion

# region setup

def ensure_labels(config: dict) -> None:
    labels = list(TYPES.values()) + [(BLOCKED_LABEL, "B60205", "Impedido")]
    labels += [(f"area:{area}", "C5DEF5", f"Área: {area}") for area in config["areas"]]
    for name, color, description in labels:
        gh("label", "create", name, "-R", config["repo"], "--color", color,
           "--description", description, "--force")


def ensure_columns(config: dict, number: str) -> None:
    fields = gh_json("project", "field-list", number, "--owner", config["owner"], "--format", "json")["fields"]
    by_name = {field["name"]: field for field in fields}
    if "Prioridade" not in by_name:
        gh("project", "field-create", number, "--owner", config["owner"], "--name", "Prioridade",
           "--data-type", "SINGLE_SELECT", "--single-select-options", ",".join(PRIORITIES))

    status = by_name["Status"]
    if [option["name"] for option in status.get("options", [])] == COLUMN_NAMES:
        return
    # New options get new ids, which would clear the column of every existing card.
    if board_items({**config, "project_number": number}):
        raise KanbanError("The board has cards and its columns differ. Edit the Status options on the "
                          f"GitHub page instead. Expected: {', '.join(COLUMN_NAMES)}")
    query = ("mutation($field: ID!, $options: [ProjectV2SingleSelectFieldOptionInput!]) {"
             " updateProjectV2Field(input: {fieldId: $field, singleSelectOptions: $options})"
             " { clientMutationId } }")
    options = [{"name": n, "color": c, "description": d} for n, c, d in COLUMNS]
    gh("api", "graphql", "--input", "-",
       stdin=json.dumps({"query": query, "variables": {"field": status["id"], "options": options}}))


def cmd_setup(config: dict, args) -> None:
    number = config.get("project_number")
    if not number:
        projects = gh_json("project", "list", "--owner", config["owner"], "--format", "json", "-L", "100")
        match = next((p for p in projects["projects"] if p["title"] == config["project_title"]), None)
        if not match:
            match = gh_json("project", "create", "--owner", config["owner"],
                            "--title", config["project_title"], "--format", "json")
        number = match["number"]
        config["project_number"] = number
        CONFIG_PATH.write_text(json.dumps(config, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        gh("project", "link", str(number), "--owner", config["owner"], "--repo", config["repo"])
    ensure_labels(config)
    ensure_columns(config, str(number))
    print(f"Board ready: https://github.com/orgs/{config['owner']}/projects/{number}")

# endregion


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)

    def command(name: str, handler) -> argparse.ArgumentParser:
        child = sub.add_parser(name)
        child.set_defaults(handler=handler)
        return child

    command("setup", cmd_setup)
    check = command("check", cmd_check)
    new = command("new", cmd_new)
    for child in (check, new):
        child.add_argument("--tipo", required=True, choices=TYPES)
        child.add_argument("--titulo", required=True)
        child.add_argument("--body-file", required=True)
    new.add_argument("--area", required=True)
    new.add_argument("--prio", default="P2", choices=PRIORITIES)
    new.add_argument("--coluna", default="Backlog")
    new.add_argument("--parent", type=int)
    new.add_argument("--force", action="store_true")

    update = command("update", cmd_update)
    update.add_argument("number", type=int)
    update.add_argument("--titulo")
    update.add_argument("--body-file")
    update.add_argument("--area")
    update.add_argument("--prio", choices=PRIORITIES)

    move = command("move", cmd_move)
    move.add_argument("number", type=int)
    move.add_argument("column")
    move.add_argument("--confirmado", action="store_true")

    note = command("note", cmd_note)
    note.add_argument("number", type=int)
    note.add_argument("--tipo", required=True, choices=NOTE_KINDS)
    note.add_argument("--text", required=True)

    command("show", cmd_show).add_argument("number", type=int)
    listing = command("list", cmd_list)
    listing.add_argument("--coluna", choices=COLUMN_NAMES)
    listing.add_argument("--area")
    listing.add_argument("--tipo", choices=TYPES)
    command("progress", cmd_progress)
    command("find", cmd_find).add_argument("text")
    return parser


def main(argv: list[str] | None = None) -> int:
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8")
    args = build_parser().parse_args(argv)
    try:
        args.handler(load_config(), args)
    except (KanbanError, OSError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
