import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().with_name("check_skill.py")


class CheckSkillTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name).resolve()

    def write(self, path, text):
        file = self.root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(text, encoding="utf-8")

    def check(self, path):
        return subprocess.run(
            [sys.executable, SCRIPT, self.root / path], check=False, capture_output=True, text=True
        )

    def test_valid_skill_passes(self):
        self.write(
            "good/SKILL.md",
            "---\nname: good\ndescription: >-\n  Does a thing.\n  Use when asked.\n---\n"
            "See [details](references/details.md) and `references/`.\n"
            "```md\n[example](missing.md)\n```\n",
        )
        self.write("good/references/details.md", "# Details\n")

        result = self.check("good")

        self.assertEqual((result.returncode, result.stdout), (0, ""))

    def test_body_size_limits(self):
        for body, expected, code in (
            ("x\n" * 150, None, 0),
            ("x\n" * 151, "warning: SKILL.md: body is 151 lines", 0),
            ("x\n" * 499, "warning: SKILL.md: body is 499 lines", 0),
            ("x\n" * 500, "error: SKILL.md: body is 500 lines", 1),
            ("x" * 13500, None, 0),
            ("x" * 13503, "error: SKILL.md: body is about 5001 tokens", 1),
            (
                "「" + "あ" * 4999 + "」",
                "error: SKILL.md: body is about 5001 tokens",
                1,
            ),
        ):
            with self.subTest(size=len(body), code=code):
                self.write(
                    "edge/SKILL.md",
                    f"---\nname: edge\ndescription: Does it.\n---\n\n{body}\n",
                )

                result = self.check("edge")

                self.assertEqual(result.returncode, code)
                self.assertIn(expected or "", result.stdout)
                if expected is None:
                    self.assertEqual(result.stdout, "")

    def test_description_size_limits(self):
        for length, expected, code in (
            (500, "", 0),
            (501, "warning: description: 501 characters", 0),
            (1024, "warning: description: 1024 characters", 0),
            (1025, "error: description: 1025 characters", 1),
        ):
            with self.subTest(length=length):
                self.write(
                    "edge/SKILL.md",
                    f"---\nname: edge\ndescription: {'x' * length}\n---\n",
                )

                result = self.check("edge")

                self.assertEqual(result.returncode, code)
                self.assertIn(expected, result.stdout)
                self.assertEqual(result.stdout == "", expected == "")

    def test_reports_each_problem(self):
        self.write(
            "bad/SKILL.md",
            f"---\nname: claude-Bad\ndescription: {'x' * 1025}\n---\n"
            "Run `scripts/gone.sh` or `scripts\\win.py`.\n" + "x\n" * 150,
        )
        self.write("bad/references/orphan.md", "line\n" * 101)

        result = self.check("bad")

        self.assertEqual(result.returncode, 1)
        for expected in (
            "lowercase",
            "reserved word",
            "does not match directory",
            "1025 characters",
            "aim for 150",
            "'scripts/gone.sh' does not exist",
            "needs forward slashes",
            "orphan.md: link it directly",
            "table of contents",
        ):
            self.assertIn(expected, result.stdout)

    def test_reports_prose_and_script_problems(self):
        self.write(
            "utils/SKILL.md",
            "---\nname: utils\ndescription: You can use this.\n---\n"
            "Use v1 before August 2025.\n手順を読む。\n[doc](references/doc2.md)\n",
        )
        self.write("utils/references/doc2.md", "# Doc\n")
        self.write("utils/scripts/run.py", "import json\nimport pypdf\n")
        self.write("utils/scripts/broken.py", "def (\n")

        output = self.check("utils").stdout

        for expected in (
            "too vague",
            "third person",
            "'before August 2025' will go stale",
            "Japanese outside quotes",
            "doc2.md: name the file after its content",
            "run.py: say in SKILL.md",
            "run.py: document its purpose",
            "package 'pypdf'",
            "broken.py: syntax error on line 1",
        ):
            self.assertIn(expected, output)
        self.assertNotIn("'json'", output)

    def test_allows_quoted_and_historical_text(self):
        self.write(
            "fine/SKILL.md",
            "---\nname: fine\ndescription: Does it. Use for '日本語で' or \"help you\".\n---\n"
            "Run `scripts/go.sh`.\n\n## Old patterns\n\nUsed v1 until 2025.\n",
        )
        self.write("fine/scripts/go.sh", "# Usage: go.sh\n")

        self.assertEqual(self.check("fine").stdout, "")

    def test_warns_about_claude_only_features(self):
        self.write(
            "only/SKILL.md",
            "---\nname: only\ndescription: Does it.\ncontext: fork\nmetadata:\n  owner: me\n---\n"
            "- Diff: !`git diff`\n- Input: $ARGUMENTS\n",
        )

        result = self.check("only")

        self.assertEqual(result.returncode, 0)
        self.assertEqual(len(result.stdout.splitlines()), 3)
        for expected in ("'context'", "!`command`", "$ARGUMENTS"):
            self.assertIn(expected, result.stdout)

    def test_ignores_exclamation_before_ordinary_code(self):
        self.write(
            "plain/SKILL.md",
            "---\nname: plain\ndescription: Does it.\n---\nStop!`x` Run `git diff`.\n",
        )

        self.assertEqual(self.check("plain").stdout, "")

    def check_description(self, value):
        self.write("edge/SKILL.md", f"---\nname: edge\ndescription: {value}\n---\n")
        return self.check("edge").stdout

    def test_reports_descriptions_yaml_cannot_read(self):
        for value in (
            "Checks. Use when: asked",
            "Fixes issue #12 today",
            "`git` helper",
            "[beta] Does it.",
            "'Use for 'x' only'",
        ):
            with self.subTest(value=value):
                self.assertIn("as YAML", self.check_description(value))

    def test_accepts_ordinary_descriptions(self):
        for value in (
            "Handles I/O errors, i.e. retries.",
            "Use for 'what's your plan' or 'don't touch my files'.",
            '"Use when: asked"',
            "'It''s fine: really'",
            ">-\n  Use when: asked #1",
        ):
            with self.subTest(value=value):
                self.assertEqual(self.check_description(value), "")

    def test_rejects_misplaced_hyphens(self):
        for name in ("-foo", "foo-", "foo--bar"):
            with self.subTest(name=name):
                self.write(
                    f"{name}/SKILL.md",
                    f"---\nname: {name}\ndescription: Does it.\n---\n",
                )

                self.assertIn("inner hyphens", self.check(name).stdout)

    def test_uses_the_name_of_a_symlinked_skill(self):
        self.write("store/SKILL.md", "---\nname: linked\ndescription: Does it.\n---\n")
        (self.root / "linked").symlink_to(self.root / "store")

        self.assertEqual(self.check("linked").stdout, "")
        self.assertEqual(self.check("linked/SKILL.md").stdout, "")

    def test_allows_helper_modules_linked_contents_and_dates_in_code(self):
        self.write(
            "app/SKILL.md",
            "---\nname: app\ndescription: Does it.\n---\n"
            "Run `scripts/run.py`. See [guide](references/guide.md).\n"
            "`git log --since 2024-01-01`\n\n## Old patterns\n\n### v1\n\nUsed until 2025.\n",
        )
        self.write("app/references/guide.md", "1. [One](#one)\n" + "line\n" * 101)
        self.write(
            "app/scripts/run.py",
            '"""Usage: run.py"""\nimport core\nfrom lib.extra import x\n',
        )
        self.write("app/scripts/core.py", "x = 1\n")
        self.write("app/scripts/lib/extra.py", "x = 1\n")

        self.assertEqual(self.check("app").stdout, "")

    def test_warns_about_missing_script_in_command(self):
        self.write(
            "cmd/SKILL.md",
            "---\nname: cmd\ndescription: Does it.\n---\n```sh\npython3 scripts/gone.py x\n```\n",
        )

        self.assertIn("'scripts/gone.py' does not exist", self.check("cmd").stdout)

    def test_unreadable_skill_does_not_stop_the_others(self):
        (self.root / "bin").mkdir()
        (self.root / "bin/SKILL.md").write_bytes(b"\xff\xfe")

        result = subprocess.run(
            [sys.executable, SCRIPT, self.root / "bin", self.root / "absent"],
            check=False,
            capture_output=True,
            text=True,
        )

        self.assertIn("bin: error: cannot read", result.stdout)
        self.assertIn("absent: error: SKILL.md: missing", result.stdout)

    def test_reports_unregistered_and_untracked_skill(self):
        subprocess.run(["git", "init", "-q", self.root], check=True)
        self.write("agents/skills/README.md", "# Skills\n")
        self.write(
            "agents/skills/new/SKILL.md", "---\nname: new\ndescription: Does it.\n---\n"
        )

        result = self.check("agents/skills/new")

        self.assertIn("add 'new' to the skill list", result.stdout)
        self.assertIn("SKILL.md: untracked", result.stdout)

    def test_missing_skill_fails(self):
        self.assertEqual(self.check("absent").returncode, 1)


if __name__ == "__main__":
    unittest.main()
