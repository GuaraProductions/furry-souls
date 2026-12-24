"""Tests of call_depth.py. Run: tools/lint/.venv/Scripts/python tools/lint/test_call_depth.py"""

import tempfile
import unittest
from pathlib import Path

import call_depth

CHAIN = """class_name Chain
extends Node

func _ready() -> void:
	a()

func a() -> void:
	b()

func b() -> void:
	c()

func c() -> void:
	d()

func d() -> void:
	pass
"""
STATE = """class_name State
extends Node

func enter() -> void:
	pass

func update() -> void:
	pass
"""
MACHINE = """class_name Machine
extends Node

var current: State

func _process(_delta: float) -> void:
	current.update()

func go() -> void:
	current.enter()
"""


class CallDepthTest(unittest.TestCase):
    def check(self, files: dict[str, str], limit: int = 3) -> call_depth.Report:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "project.godot").write_text("config_version=5\n", encoding="utf-8")
            (root / "game").mkdir()
            for name, text in files.items():
                (root / "game" / name).write_text(text, encoding="utf-8")
            return call_depth.check(root, limit)

    def depths(self, files: dict[str, str]) -> dict[str, int]:
        report = self.check(files, limit=0)
        return {call_depth.label(f.entry): f.depth for f in report.findings}

    def test_warns_above_the_limit_with_the_path(self) -> None:
        report = self.check({"chain.gd": CHAIN})
        self.assertEqual([f.depth for f in report.findings], [4])
        self.assertEqual(
            [call_depth.label(f) for f in report.findings[0].path],
            ["chain._ready", "chain.a", "chain.b", "chain.c", "chain.d"],
        )

    def test_no_warning_at_the_limit(self) -> None:
        self.assertEqual(self.check({"chain.gd": CHAIN}, limit=4).findings, [])

    def test_ignore_needs_a_reason(self) -> None:
        for reason, count in {" the flow has 4 steps": 0, "": 1}.items():
            text = CHAIN.replace("func _ready", f"# call-depth:ignore{reason}\nfunc _ready")
            self.assertEqual(len(self.check({"chain.gd": text}).findings), count)

    def test_reports_an_ignore_that_is_not_necessary(self) -> None:
        text = CHAIN.replace("func _ready", "# call-depth:ignore old\nfunc _ready")
        self.assertIn("not necessary", self.check({"chain.gd": text}, limit=4).infos[0])

    def test_pure_query_does_not_count(self) -> None:
        text = "extends Node\n\nvar n: int = 0\n\nfunc _ready() -> void:\n\tprint(q())\n\nfunc q() -> int:\n\treturn n\n"
        self.assertEqual(self.depths({"x.gd": text}), {})

    def test_query_that_changes_state_counts(self) -> None:
        for change in ("n = 1", "items.clear()"):
            text = (
                "extends Node\n\nvar n: int = 0\nvar items: Array[int] = []\n\n"
                f"func _ready() -> void:\n\tprint(q())\n\nfunc q() -> int:\n\t{change}\n\treturn n\n"
            )
            self.assertEqual(self.depths({"x.gd": text}), {"x._ready": 1})

    def test_super_does_not_count(self) -> None:
        base = "class_name Base\nextends Node\n\nfunc _ready() -> void:\n\twork()\n\nfunc work() -> void:\n\tpass\n"
        child = "class_name Child\nextends Base\n\nfunc _ready() -> void:\n\tsuper._ready()\n"
        self.assertEqual(
            self.depths({"base.gd": base, "child.gd": child}), {"base._ready": 1, "child._ready": 1}
        )

    def test_signal_handler_starts_a_new_count(self) -> None:
        text = (
            "extends Node\n\nsignal hit\n\nfunc _ready() -> void:\n\thit.connect(react)\n\thit.emit()\n\n"
            "func react() -> void:\n\twork()\n\nfunc work() -> void:\n\tpass\n"
        )
        self.assertEqual(self.depths({"x.gd": text}), {"x.react": 1})

    def test_state_enter_ends_the_path_and_starts_a_new_count(self) -> None:
        idle = "class_name Idle\nextends State\n\nfunc enter() -> void:\n\twork()\n\nfunc work() -> void:\n\tpass\n"
        machine = MACHINE + "\nfunc _ready() -> void:\n\tgo()\n"
        depths = self.depths({"state.gd": STATE, "machine.gd": machine, "idle.gd": idle})
        self.assertEqual((depths["machine._ready"], depths["idle.enter"]), (2, 1))

    def test_override_must_be_in_the_same_scene(self) -> None:
        deep = "extends State\n\nfunc update() -> void:\n\twork()\n\nfunc work() -> void:\n\tpass\n"
        scene = (
            "[gd_scene format=3]\n\n"
            '[ext_resource type="Script" path="res://game/machine.gd" id="1"]\n'
            '[ext_resource type="Script" path="res://game/%s.gd" id="2"]\n\n'
            '[node name="M" type="Node"]\nscript = ExtResource("1")\n\n'
            '[node name="S" type="Node" parent="."]\nscript = ExtResource("2")\n'
        )
        files = {"state.gd": STATE, "machine.gd": MACHINE, "deep.gd": deep}
        flat = {"flat.gd": "extends State\n", "a.tscn": scene % "flat"}
        # The deep state is in a scene of its own, without the machine.
        other = {"b.tscn": scene.replace("machine", "flat") % "deep"}
        self.assertEqual(self.depths({**files, **flat, **other})["machine._process"], 1)
        self.assertEqual(self.depths({**files, "a.tscn": scene % "deep"})["machine._process"], 2)

    def test_recursion_ends(self) -> None:
        text = "extends Node\n\nfunc _ready() -> void:\n\ta()\n\nfunc a() -> void:\n\tb()\n\nfunc b() -> void:\n\ta()\n"
        self.assertEqual(self.depths({"x.gd": text}), {"x._ready": 2})

    def test_reads_a_script_with_a_bom(self) -> None:
        self.assertEqual(len(self.check({"chain.gd": "\ufeff" + CHAIN}).findings), 1)

    def test_parse_error_stops_the_check(self) -> None:
        with self.assertRaises(call_depth.CheckError):
            self.check({"x.gd": "extends Node\n\nfunc _ready( -> void:\n"})


if __name__ == "__main__":
    unittest.main()
