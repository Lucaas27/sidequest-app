"""Regression test: checks.sh must leave the worktree exactly as it found it.

Runs a copy of factory/checks.sh in a throwaway git repo with fake flutter, dart
and python commands on PATH. Each fake misbehaves in one way that has happened
for real (Flutter rewriting analysis_options.yaml, Python writing __pycache__).
The run must fail on those. A clean run, and a run that starts with the user's
own uncommitted file, must pass.

Run: python3 factory/tests/test_checks_guard.py
"""

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CHECKS = ROOT / "factory" / "checks.sh"

OK = "#!/usr/bin/env bash\nexit 0\n"
FLUTTER_REWRITES_ANALYSIS = (
    "#!/usr/bin/env bash\n"
    'if [ "$1" = pub ]; then echo "Upgrading analysis_options.yaml"; '
    "echo 'analyzer: {}' >> analysis_options.yaml; fi\n"
)
PYTHON_WRITES_BYTECODE = (
    "#!/usr/bin/env bash\n"
    "mkdir -p factory/tests/__pycache__ && touch factory/tests/__pycache__/guard.cpython-313.pyc\n"
)


class CheckGuardTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.repo = Path(self._tmp.name) / "repo"
        self.bin = Path(self._tmp.name) / "bin"
        self.repo.mkdir()
        self.bin.mkdir()
        shutil.copy(CHECKS, self.repo / "checks.sh")
        (self.repo / "analysis_options.yaml").write_text("include: flutter.yaml\n")
        self._git("init", "-q")
        self._git("add", "-A")
        self._git("-c", "user.name=test", "-c", "user.email=test@example.invalid",
                  "commit", "-q", "-m", "init")

    def tearDown(self):
        self._tmp.cleanup()

    def _git(self, *args):
        subprocess.run(["git", *args], cwd=self.repo, check=True, capture_output=True)

    def _shim(self, name, body):
        path = self.bin / name
        path.write_text(body)
        path.chmod(0o755)

    def _run(self, flutter=OK, python=OK):
        self._shim("flutter", flutter)
        self._shim("dart", OK)
        self._shim("python-shim", python)
        env = {
            **os.environ,
            "PATH": f"{self.bin}{os.pathsep}{os.environ['PATH']}",
            "FACTORY_PYTHON": str(self.bin / "python-shim"),
        }
        return subprocess.run(["bash", "checks.sh"], cwd=self.repo, env=env,
                              capture_output=True, text=True)

    def test_clean_run_passes(self):
        res = self._run()
        self.assertEqual(res.returncode, 0, res.stderr)

    def test_rewritten_tracked_file_fails(self):
        res = self._run(flutter=FLUTTER_REWRITES_ANALYSIS)
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("changed the worktree", res.stderr)
        self.assertIn("analysis_options.yaml", res.stderr)

    def test_new_bytecode_file_fails(self):
        res = self._run(python=PYTHON_WRITES_BYTECODE)
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("__pycache__", res.stderr)

    def test_preexisting_user_changes_do_not_fail_the_guard(self):
        # The guard compares before and after, so a dirty tree the run leaves
        # alone must pass.
        (self.repo / "notes.txt").write_text("the user's own file\n")
        res = self._run()
        self.assertEqual(res.returncode, 0, res.stderr)


if __name__ == "__main__":
    unittest.main()
