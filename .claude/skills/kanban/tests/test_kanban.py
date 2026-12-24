"""Run: python -m unittest discover -s .claude/skills/kanban/tests"""
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCRIPT = HERE.parent / "scripts" / "kanban.py"
SYNTAX = (HERE.parent / "references" / "sintaxe.md").read_text(encoding="utf-8")


def template(section: str) -> str:
    """The examples in sintaxe.md must pass the validator that enforces them."""
    part = SYNTAX.split(f"\n## {section}\n", 1)[1]
    return part.split("````markdown\n", 1)[1].split("\n````", 1)[0]


class KanbanTest(unittest.TestCase):
    def setUp(self):
        self.dir = Path(tempfile.mkdtemp())
        config = {"owner": "org", "repo": "org/repo", "project_title": "t",
                  "project_number": 1, "areas": ["turnos", "itens"]}
        (self.dir / "config.json").write_text(json.dumps(config), encoding="utf-8")
        self.env = {**os.environ, "KANBAN_CONFIG": str(self.dir / "config.json"),
                    "KANBAN_GH": str(HERE / "fake_gh.py"), "FAKE_GH_STATE": str(self.dir / "state.json")}

    def run_cli(self, *args):
        return subprocess.run([sys.executable, str(SCRIPT), *args], env=self.env,
                              capture_output=True, text=True, encoding="utf-8")

    def body(self, text):
        path = self.dir / "body.md"
        path.write_text(text, encoding="utf-8")
        return str(path)

    def new_bug(self, title="turnos: jogo trava quando atirador morre"):
        return self.run_cli("new", "--tipo", "bug", "--titulo", title, "--area", "turnos",
                            "--body-file", self.body(template("Bug").replace("<arquivo>", "game")))

    def issue(self, number="1"):
        return json.loads((self.dir / "state.json").read_text(encoding="utf-8"))["issues"][number]

    def test_templates_are_valid(self):
        for kind, section in (("historia", "História"), ("bug", "Bug"), ("funcionalidade", "Funcionalidade")):
            body = template(section).replace("<arquivo>", "game")
            result = self.run_cli("check", "--tipo", kind, "--titulo", "x: y", "--body-file", self.body(body))
            self.assertEqual(result.returncode, 0, f"{kind}: {result.stderr}")

    def test_rejects_incomplete_scenario_and_secret(self):
        body = re.sub(r"(?m)^\s*Então.*$", "", template("História")) + "\noauth:abcdefghij1234567890"
        result = self.run_cli("check", "--tipo", "historia", "--titulo", "x: y", "--body-file", self.body(body))
        self.assertIn("Então", result.stderr)
        self.assertIn("secret", result.stderr)

    def test_new_sets_board_fields_and_blocks_duplicate(self):
        self.assertEqual(self.new_bug().returncode, 0)
        self.assertEqual((self.issue()["status"], self.issue()["prioridade"]), ("Backlog", "P2"))
        duplicate = self.new_bug()
        self.assertEqual(duplicate.returncode, 1)
        self.assertIn("#1", duplicate.stderr)

    def test_new_accepts_card_that_the_board_already_added(self):
        self.env["FAKE_GH_ALREADY_ON_BOARD"] = "1"
        self.assertEqual(self.new_bug().returncode, 0)
        self.assertEqual(self.issue()["status"], "Backlog")

    def test_done_needs_confirmation_and_closes(self):
        self.new_bug()
        self.assertEqual(self.run_cli("move", "1", "Concluído").returncode, 1)
        self.assertEqual(self.run_cli("move", "1", "Concluído", "--confirmado").returncode, 0)
        self.assertEqual(self.issue()["state"], "CLOSED")
        self.run_cli("move", "1", "Em andamento")
        self.assertEqual(self.issue()["state"], "OPEN")

    def test_block_note_and_list(self):
        self.new_bug()
        self.run_cli("note", "1", "--tipo", "bloqueio", "--text", "Falta a arte.")
        self.assertIn({"name": "bloqueado"}, self.issue()["labels"])
        self.assertIn("bloqueado", self.run_cli("list").stdout)


if __name__ == "__main__":
    unittest.main()
