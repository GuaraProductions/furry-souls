"""Offline stand-in for gh. State lives in the JSON file named by FAKE_GH_STATE."""
import json
import os
import sys
from pathlib import Path

path = Path(os.environ["FAKE_GH_STATE"])
state = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {"issues": {}, "calls": []}
args = sys.argv[1:]
state["calls"].append(args)


def value(flag):
    return args[args.index(flag) + 1] if flag in args else None


def values(flag):
    return [args[i + 1] for i, a in enumerate(args) if a == flag]


def body():
    return Path(value("--body-file")).read_text(encoding="utf-8") if "--body-file" in args else None


def number_from_url():
    return value("--url").rsplit("/", 1)[-1]


out = ""
kind = args[:2]
if kind == ["project", "item-add"] and os.environ.get("FAKE_GH_ALREADY_ON_BOARD"):
    sys.exit("GraphQL: Content already exists in this project (addProjectV2ItemById)")
if kind == ["issue", "create"]:
    number = str(len(state["issues"]) + 1)
    url = f"https://github.com/{value('-R')}/issues/{number}"
    state["issues"][number] = {"number": int(number), "title": value("--title"), "body": body(),
                               "state": "OPEN", "url": url, "labels": [{"name": n} for n in values("--label")]}
    out = url
elif kind == ["issue", "view"]:
    out = json.dumps(state["issues"][args[2]])
elif kind == ["issue", "list"]:
    out = json.dumps(list(state["issues"].values()))
elif kind in (["issue", "close"], ["issue", "reopen"]):
    state["issues"][args[2]]["state"] = "CLOSED" if args[1] == "close" else "OPEN"
elif kind == ["issue", "edit"]:
    issue = state["issues"][args[2]]
    names = [l["name"] for l in issue["labels"] if l["name"] not in values("--remove-label")]
    issue["labels"] = [{"name": n} for n in names + values("--add-label")]
    issue["title"] = value("--title") or issue["title"]
    issue["body"] = body() or issue["body"]
elif kind == ["issue", "comment"]:
    state["issues"][args[2]].setdefault("comments", []).append(body())
elif kind == ["project", "item-edit"]:
    state["issues"][number_from_url()][value("--field").lower()] = value("--value")
elif kind == ["project", "item-list"]:
    out = json.dumps({"items": [
        {"content": {"number": i["number"], "title": i["title"]}, "status": i.get("status"),
         "prioridade": i.get("prioridade"), "labels": [l["name"] for l in i["labels"]]}
        for i in state["issues"].values()]})

path.write_text(json.dumps(state, ensure_ascii=False), encoding="utf-8")
sys.stdout.buffer.write(out.encode("utf-8"))
