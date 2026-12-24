"""Checks the "Shallow call stacks" rule of CLAUDE.md.

Usage:
    python tools/lint/call_depth.py --setup      Install the dependencies (one time).
    python tools/lint/call_depth.py              Check game/ with a limit of 3 calls.
    python tools/lint/call_depth.py --max 4      Use a different limit.

Exit code: 0 clean, 1 warnings, 2 the check could not run.

sangsik-gdscript-graph parses the scripts and resolves the calls. This script adds
the overrides, the states that each scene has, and the depth of each entry point.

How the calls are counted:
- An entry point is an engine callback, a signal handler, or `State.enter`/`State.exit`.
- A call to `State.enter` or `State.exit` counts, and the path stops there.
- `super` calls, engine calls and logger calls do not count.
- A pure query (returns a value and changes nothing) does not count.
- A recursive call is not followed.

Exception: write `# call-depth:ignore <reason>` above the `func` line of the entry point.
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import sqlite3
import subprocess
import sys
import tempfile
from collections import defaultdict
from dataclasses import dataclass, field
from pathlib import Path

DEFAULT_MAX = 3
SOURCE_DIR = "game"
TOOL_DIR = Path(__file__).resolve().parent
VENV_DIR = TOOL_DIR / ".venv"
VENV_PYTHON = VENV_DIR / ("Scripts/python.exe" if os.name == "nt" else "bin/python")
GDTOOLKIT = "gdtoolkit==4.8.0"
# Installed with --no-deps: the MCP server of this package is not used.
GRAPH = (
    "sangsik-gdscript-graph @ git+https://github.com/Eomsangsik/sangsik-gdscript-graph"
    "@f36f77c4a82e8a16acdafafc211ddbbecb077681"
)

ENGINE_CALLBACKS = {
    "_ready", "_process", "_physics_process", "_input", "_unhandled_input",
    "_unhandled_key_input", "_gui_input", "_enter_tree", "_exit_tree", "_notification",
}
STATE_CLASS = "State"
STATE_BOUNDARIES = {"enter", "exit"}
LOGGER_CLASS = "LogService"
IGNORE = re.compile(r"#\s*call-depth:ignore\b[ \t]*(.*)")
BOM = b"\xef\xbb\xbf"

ASSIGNMENT = re.compile(r"^\s*(\w+)([\w.]*)(?:\[.*\])?\s*(?:[-+*/%&|^]|\*\*|<<|>>)?=(?!=)")
# Engine methods that change their receiver.
MUTATOR = re.compile(
    r"(\w+)\.(?:append|append_array|push_back|push_front|pop_back|pop_front|pop_at|insert|"
    r"erase|clear|resize|sort|sort_custom|shuffle|reverse|merge|remove_at|emit|connect|"
    r"disconnect|play|stop|start|queue_free|reparent|move_and_slide|"
    r"(?:set|add|remove)_\w+)\("
)

Function = tuple[str, str]  # (res:// path, function name)


class CheckError(Exception):
    """The check could not run, so there is no reliable result."""


@dataclass
class Finding:
    entry: Function
    line: int
    depth: int
    path: list[Function]


@dataclass
class Report:
    findings: list[Finding] = field(default_factory=list)
    infos: list[str] = field(default_factory=list)
    entry_count: int = 0


def label(function: Function) -> str:
    return f"{Path(function[0]).stem}.{function[1]}"


# --- Input -----------------------------------------------------------------


def copy_sources(project: Path, target: Path) -> None:
    """Copies the scripts and scenes without a BOM, which the parser rejects."""
    source = project / SOURCE_DIR
    if not source.is_dir():
        raise CheckError(f"directory not found: {source}")
    shutil.copy(project / "project.godot", target)
    for file in sorted(source.rglob("*")):
        if file.suffix in {".gd", ".tscn"}:
            copy = target / file.relative_to(project)
            copy.parent.mkdir(parents=True, exist_ok=True)
            copy.write_bytes(file.read_bytes().removeprefix(BOM))


class Scenes:
    """The scripts of each scene. A script includes its base scripts."""

    def __init__(self, root: Path, ancestors) -> None:
        self.direct: dict[str, set[str]] = {}
        instances: dict[str, set[str]] = {}
        for file in sorted(root.rglob("*.tscn")):
            text = file.read_text(encoding="utf-8")
            paths: dict[str, str] = {}
            for tag in re.findall(r"^\[ext_resource .*\]", text, re.M):
                path, key = re.search(r'\bpath="([^"]+)"', tag), re.search(r'\bid="([^"]+)"', tag)
                if path and key:
                    paths[key[1]] = path[1]
            scripts = re.findall(r'^script = ExtResource\("([^"]+)"\)', text, re.M)
            nested = re.findall(r'\binstance=ExtResource\("([^"]+)"\)', text)
            scene = "res://" + file.relative_to(root).as_posix()
            self.direct[scene] = {a for s in scripts if s in paths for a in ancestors(paths[s])}
            instances[scene] = {paths[n] for n in nested if n in paths}
        self.all = {scene: self._collect(scene, instances, set()) for scene in self.direct}
        self.node_scripts = set().union(*self.all.values())

    def _collect(self, scene: str, instances: dict[str, set[str]], seen: set[str]) -> set[str]:
        if scene not in self.direct or scene in seen:
            return set()
        seen.add(scene)
        found = set(self.direct[scene])
        for nested in instances[scene]:
            found |= self._collect(nested, instances, seen)
        return found

    def owners(self, script: str) -> list[str]:
        return sorted(s for s, scripts in self.direct.items() if script in scripts)


# --- Graph -----------------------------------------------------------------


class CallGraph:
    def __init__(self, root: Path, database: sqlite3.Connection) -> None:
        self._base = dict(database.execute("SELECT res_path, extends FROM files"))
        self._by_class = {
            name: path
            for path, name in database.execute("SELECT res_path, class_name FROM files")
            if name
        }
        self._lines = {
            path: (root / path.removeprefix("res://")).read_text(encoding="utf-8").split("\n")
            for path in self._base
        }
        symbols = {
            key: (path, name)
            for key, path, name in database.execute(
                "SELECT id, res_path, name FROM symbols WHERE kind = 'function' AND scope IS NULL"
            )
        }
        self.line = {
            symbols[key]: line
            for key, line in database.execute("SELECT id, line FROM symbols")
            if key in symbols
        }
        self.functions = set(symbols.values())
        self._read_overrides()
        self._read_calls(symbols, database)
        self._impure = self._find_impure()
        self._read_entries(symbols, database)
        self.scenes = Scenes(root, self.ancestors)

    def ancestors(self, script: str) -> list[str]:
        """The script and its base scripts, nearest first."""
        found: list[str] = []
        current: str | None = script
        while current in self._base and current not in found:
            found.append(current)
            base = (self._base[current] or "").strip("\"'")
            current = self._by_class.get(base, base)
        return found

    def _read_overrides(self) -> None:
        self.overrides: dict[Function, set[Function]] = defaultdict(set)
        for path, name in self.functions:
            for base in self.ancestors(path)[1:]:
                if (base, name) in self.functions:
                    self.overrides[base, name].add((path, name))

    def _read_calls(self, symbols: dict[int, Function], database: sqlite3.Connection) -> None:
        logger = self._by_class.get(LOGGER_CLASS)
        calls: dict[Function, set[tuple[Function, bool]]] = defaultdict(set)
        for source, target, line in database.execute(
            "SELECT source_symbol_id, target_symbol_id, line FROM calls"
        ):
            if source not in symbols or target not in symbols or symbols[target][0] == logger:
                continue
            text = self._lines[symbols[source][0]][line - 1]
            is_super = re.search(rf"\bsuper(?:\.{symbols[target][1]})?\(", text) is not None
            calls[symbols[source]].add((symbols[target], is_super))
        self.calls = {source: sorted(targets) for source, targets in calls.items()}

    def _read_entries(self, symbols: dict[int, Function], database: sqlite3.Connection) -> None:
        self.boundaries = {
            f
            for f in self.functions
            if f[1] in STATE_BOUNDARIES and self._by_class.get(STATE_CLASS) in self.ancestors(f[0])
        }
        handlers = {
            symbols[key]
            for table in ("signal_connections", "scene_connections")
            for (key,) in database.execute(f"SELECT handler_symbol_id FROM {table}")
            if key in symbols
        }
        named = {f for f in self.functions if f[1] in ENGINE_CALLBACKS or f[1].startswith("_on_")}
        self.entries = sorted(named | handlers | self.boundaries)

    # A function is a pure query when it returns a value and changes nothing.

    def _find_impure(self) -> set[Function]:
        impure = {f for f in self.functions if self._has_effect(f)}
        changed = True
        while changed:
            changed = False
            for source, targets in self.calls.items():
                if source not in impure and any(
                    t in impure or self.overrides[t] & impure for t, _ in targets
                ):
                    impure.add(source)
                    changed = True
        return impure

    def _has_effect(self, function: Function) -> bool:
        header, body = self._split(function)
        returns = re.search(r"->\s*([^:]+):", header)
        if returns is None or returns[1].strip() == "void":
            return True
        names = set(re.findall(r"(\w+)\s*:", header))
        names |= set(re.findall(r"\b(?:var|for)\s+(\w+)", "\n".join(body)))
        for line in body:
            assigned = ASSIGNMENT.match(line)
            if assigned and (assigned[1] not in names or assigned[2]):
                return True
            if any(receiver not in names for receiver in MUTATOR.findall(line)):
                return True
        return False

    def _split(self, function: Function) -> tuple[str, list[str]]:
        lines = [
            re.sub(r'"(?:\\.|[^"\\])*"', '""', line).split("#")[0].rstrip()
            for line in self._lines[function[0]][self.line[function] - 1 :]
        ]
        end = next((i for i, line in enumerate(lines) if line.endswith(":")), 0)
        body: list[str] = []
        for line in lines[end + 1 :]:
            if line and not line[0].isspace():
                break
            body.append(line)
        if not lines[end].endswith(":"):  # `func f() -> int: return 1`
            body = [lines[0].split(":")[-1]]
        return " ".join(lines[: end + 1]), body

    def ignore_reason(self, function: Function) -> str | None:
        """The text after `call-depth:ignore`. None when there is no such comment."""
        lines = self._lines[function[0]]
        index = self.line[function] - 2
        while index >= 0 and lines[index].startswith(("#", "@")):
            match = IGNORE.search(lines[index])
            if match:
                return match[1].strip()
            index -= 1
        return None

    # --- Depth ---

    def deepest(self, entry: Function) -> tuple[int, list[Function]]:
        memo: dict = {}
        contexts: list[str | None] = [*self.scenes.owners(entry[0])] or [None]
        results = [self._walk(entry, c, (entry,), memo)[:2] for c in contexts]
        return max(results, key=lambda result: result[0])

    def _walk(self, function: Function, scene: str | None, stack: tuple, memo: dict):
        """Longest path from `function`: (depth, path, True when recursion cut it)."""
        if (function, scene) in memo:
            return memo[function, scene]
        depth, path, cut = 0, [function], False
        for target, is_super in self.calls.get(function, ()):
            for called, next_scene in self._dispatch(target, is_super, scene):
                if called not in self._impure:
                    continue
                if called in stack:
                    cut = True
                    continue
                if called in self.boundaries and not is_super:
                    below = (0, [called], False)
                else:
                    below = self._walk(called, next_scene, (*stack, called), memo)
                cut = cut or below[2]
                total = below[0] + (0 if is_super else 1)
                if total > depth:
                    depth, path = total, [function, *below[1]]
        if not cut:  # A cut result depends on the stack, so it is not reusable.
            memo[function, scene] = (depth, path, cut)
        return depth, path, cut

    def _dispatch(self, target: Function, is_super: bool, scene: str | None):
        """The functions that a call can run, with the scene that each one is in."""
        if is_super:
            return [(target, scene)]
        found = []
        for called in sorted({target} | self.overrides[target]):
            if called[0] not in self.scenes.node_scripts:
                found.append((called, scene))
            elif scene is not None and called[0] in self.scenes.all[scene]:
                found.append((called, scene))
            elif called == target:  # A node of a different scene.
                owners = self.scenes.owners(called[0])
                found.append((called, owners[0] if len(owners) == 1 else scene))
        return found


# --- Check -----------------------------------------------------------------


def check(project: Path, limit: int = DEFAULT_MAX) -> Report:
    from gdscript_graph.db import build_database

    with tempfile.TemporaryDirectory() as temporary:
        root = Path(temporary) / "project"
        root.mkdir()
        copy_sources(project, root)
        path = Path(temporary) / "graph.db"
        build_database(root, path)
        database = sqlite3.connect(path)
        try:
            return _inspect(root, database, limit)
        finally:
            database.close()


def _inspect(root: Path, database: sqlite3.Connection, limit: int) -> Report:
    broken = database.execute(
        "SELECT res_path, parse_error FROM files WHERE parse_error IS NOT NULL ORDER BY res_path"
    ).fetchall()
    if broken:
        raise CheckError("\n".join(f"cannot parse {p}: {e.splitlines()[0]}" for p, e in broken))
    graph = CallGraph(root, database)
    report = Report(entry_count=len(graph.entries))
    for entry in graph.entries:
        depth, path = graph.deepest(entry)
        reason = graph.ignore_reason(entry)
        where = f"{entry[0].removeprefix('res://')}:{graph.line[entry]}"
        if depth <= limit:
            if reason is not None:
                report.infos.append(f"{where}: info: call-depth:ignore is not necessary")
            continue
        if reason:
            continue
        if reason == "":
            report.infos.append(f"{where}: info: call-depth:ignore needs a reason")
        report.findings.append(Finding(entry, graph.line[entry], depth, path))
    for path, line, receiver, name in database.execute(
        "SELECT source_res_path, line, receiver, called_name FROM unresolved_calls "
        "WHERE reason = 'unknown_receiver' ORDER BY source_res_path, line, id"
    ):
        report.infos.append(
            f"{path.removeprefix('res://')}:{line}: info: call not resolved: {receiver}.{name}()"
        )
    report.findings.sort(key=lambda f: (-f.depth, f.entry))
    return report


def print_report(report: Report, limit: int) -> None:
    for finding in report.findings:
        file = finding.entry[0].removeprefix("res://")
        print(f"{file}:{finding.line}: warning: call-depth {finding.depth} (limit {limit})")
        print("    " + " > ".join(label(f) for f in finding.path))
    for info in report.infos:
        print(info)
    print(f"{len(report.findings)} warnings, {report.entry_count} entry points checked.")


def setup() -> int:
    subprocess.run([sys.executable, "-m", "venv", str(VENV_DIR)], check=True)
    pip = [str(VENV_PYTHON), "-m", "pip", "install", "--quiet", "--disable-pip-version-check"]
    subprocess.run([*pip, GDTOOLKIT], check=True)
    subprocess.run([*pip, "--no-deps", GRAPH], check=True)
    print("Setup complete.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Checks the depth of the call stacks in game/.")
    parser.add_argument("--max", type=int, default=DEFAULT_MAX, help="maximum number of calls")
    parser.add_argument("--project", type=Path, default=TOOL_DIR.parents[1])
    parser.add_argument("--setup", action="store_true", help="install the dependencies")
    args = parser.parse_args()
    if args.setup:
        return setup()
    if Path(sys.prefix).resolve() != VENV_DIR:
        if not VENV_PYTHON.exists():
            print("Run first: python tools/lint/call_depth.py --setup", file=sys.stderr)
            return 2
        return subprocess.run([str(VENV_PYTHON), str(Path(__file__).resolve()), *sys.argv[1:]]).returncode
    try:
        report = check(args.project, args.max)
    except (CheckError, OSError, sqlite3.Error) as error:
        print(f"error: {error}", file=sys.stderr)
        return 2
    print_report(report, args.max)
    return 1 if report.findings else 0


if __name__ == "__main__":
    sys.exit(main())
