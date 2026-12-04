"""Tests for factory/bin/job: dependencies, manual gates, exclusions, holds, and
adoption of an existing PR. GitHub (gh) and git are faked; no issue, PR or job
on the real repository is touched.

Run: python3.13 factory/tests/test_job.py
"""
import importlib.machinery
import importlib.util
import io
import contextlib
import json
import sys

# Checks must not write files into the worktree (see factory/checks.sh).
sys.dont_write_bytecode = True
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[2]
_loader = importlib.machinery.SourceFileLoader("factory_job", str(ROOT / "factory" / "bin" / "job"))
_spec = importlib.util.spec_from_loader("factory_job", _loader)
job = importlib.util.module_from_spec(_spec)
_loader.exec_module(job)  # __name__ is not "__main__", so main() does not run

PR43 = {
    "number": 43, "state": "OPEN", "baseRefName": "main",
    "headRefName": "feature/issue-41-design-exploration", "isCrossRepository": False,
    "closingIssuesReferences": [{"number": 41}], "url": "https://example.test/pull/43",
}


def fake_gh(routes):
    """gh_json stand-in: routes maps an argument prefix to a value or exception."""
    def gh_json(*args):
        for prefix, value in routes.items():
            if tuple(args[:len(prefix)]) == prefix:
                if isinstance(value, Exception):
                    raise value
                return value
        raise AssertionError(f"unexpected gh call: {args}")
    return gh_json


class PolicyConfigTests(unittest.TestCase):
    def test_config_declares_the_project_policy(self):
        self.assertIn(48, job.CONFIG["excluded_issues"])
        self.assertEqual([], job.CONFIG["held_issues"])  # #9 and #11 released by the user's delegation
        self.assertEqual(["device-check", "golden"], sorted(job.CONFIG["manual_gate_labels"]))
        self.assertEqual(1, job.CONFIG["concurrency"])


class DependencyTests(unittest.TestCase):
    def test_reads_only_the_depends_on_line(self):
        body = "Intro #99\n**Depends on:** #14, #16\nMentions #7 later"
        self.assertEqual([14, 16], job.dependencies(body))

    def test_empty_body_has_no_dependencies(self):
        self.assertEqual([], job.dependencies(None))
        self.assertEqual([], job.dependencies(""))

    def test_unmet_dependency_blocks(self):
        reason = job.blocker(28, [], "**Depends on:** #14, #16", lambda n: "OPEN")
        self.assertEqual("waiting on #14, #16", reason)

    def test_closed_dependency_passes(self):
        self.assertIsNone(job.blocker(41, [], "**Depends on:** #40", lambda n: "CLOSED"))

    def test_unknown_dependency_counts_as_open(self):
        with mock.patch.object(job, "gh_json", side_effect=job.Refused("no such issue")):
            self.assertEqual("OPEN", job.issue_state(999))


class BlockerTests(unittest.TestCase):
    def test_coordination_issue_is_excluded(self):
        self.assertIn("excluded", job.blocker(48, ["factory"], "", lambda n: "OPEN"))

    def test_held_issues_are_blocked(self):
        with mock.patch.dict(job.CONFIG, {"held_issues": [9, 11]}):
            for n in (9, 11):
                self.assertIn("on hold", job.blocker(n, ["factory"], "", lambda n: "CLOSED"))

    def test_released_issue_is_not_blocked_by_a_hold(self):
        self.assertIsNone(job.blocker(11, ["factory"], "**Depends on:** #10", lambda n: "CLOSED"))

    def test_visual_review_is_no_longer_a_manual_gate(self):
        self.assertIsNone(job.blocker(30, ["factory", "visual-review"], "", lambda n: "CLOSED"))

    def test_manual_gate_label_blocks_even_when_dependencies_are_met(self):
        reason = job.blocker(24, ["factory", "device-check"], "**Depends on:** #17", lambda n: "CLOSED")
        self.assertEqual("manual gate device-check: a person runs it", reason)

    def test_plain_issue_with_met_dependencies_is_not_blocked(self):
        self.assertIsNone(job.blocker(12, ["factory"], "**Depends on:** #10", lambda n: "CLOSED"))


class AdoptionProblemTests(unittest.TestCase):
    def test_pr43_can_be_adopted_for_issue41(self):
        self.assertEqual([], job.adoption_problems(41, PR43, [PR43]))

    def test_pr_must_close_the_issue(self):
        problems = job.adoption_problems(28, PR43, [PR43])
        self.assertTrue(any("doesn't close issue #28" in p for p in problems))

    def test_pr_must_target_the_base_branch(self):
        pr = dict(PR43, baseRefName="develop")
        self.assertTrue(any("targets develop" in p for p in job.adoption_problems(41, pr, [pr])))

    def test_fork_pr_is_refused(self):
        pr = dict(PR43, isCrossRepository=True)
        self.assertTrue(any("fork" in p for p in job.adoption_problems(41, pr, [pr])))

    def test_closed_pr_is_refused(self):
        pr = dict(PR43, state="MERGED")
        self.assertTrue(any("not open" in p for p in job.adoption_problems(41, pr, [pr])))

    def test_second_open_pr_for_the_same_issue_is_refused(self):
        other = {"number": 50, "closingIssuesReferences": [{"number": 41}]}
        problems = job.adoption_problems(41, PR43, [PR43, other])
        self.assertTrue(any("#50 also close issue #41" in p for p in problems))


class CreateWorktreeTests(unittest.TestCase):
    def _run_with(self, rev_parse_outputs, adopted=True):
        calls = []

        def fake_run(cmd, cwd=None, check=True):
            calls.append(cmd)
            if cmd[:3] == ["git", "rev-parse", "--verify"]:
                rc = 0 if rev_parse_outputs.get("local") is not None else 1
                return subprocess.CompletedProcess(cmd, rc, stdout="", stderr="")
            if cmd[:2] == ["git", "rev-parse"]:
                key = cmd[2]
                out = rev_parse_outputs.get("origin" if key.startswith("origin/") else "local", "")
                return subprocess.CompletedProcess(cmd, 0, stdout=out + "\n", stderr="")
            return subprocess.CompletedProcess(cmd, 0, stdout="", stderr="")

        with tempfile.TemporaryDirectory() as tmp:
            j = {"branch": "feature/issue-41-design-exploration", "adopted": adopted,
                 "worktree": str(Path(tmp) / "wt"), "id": "001-x"}
            with mock.patch.object(job, "run", side_effect=fake_run):
                job.create_worktree(j)
        return calls

    def test_adopted_branch_is_tracked_not_recreated(self):
        calls = self._run_with({"origin": "abc"})
        worktree_add = [c for c in calls if c[:3] == ["git", "worktree", "add"]]
        self.assertEqual(1, len(worktree_add))
        self.assertEqual(
            ["git", "worktree", "add", "--track", "-b", "feature/issue-41-design-exploration"],
            worktree_add[0][:6])
        self.assertEqual("origin/feature/issue-41-design-exploration", worktree_add[0][-1])
        self.assertNotIn("-B", worktree_add[0])
        self.assertFalse(any("origin/main" in c for c in calls))

    def test_adopted_local_branch_matching_origin_is_reused(self):
        calls = self._run_with({"local": "abc", "origin": "abc"})
        worktree_add = [c for c in calls if c[:3] == ["git", "worktree", "add"]][0]
        self.assertNotIn("-b", worktree_add)
        self.assertEqual("feature/issue-41-design-exploration", worktree_add[-1])

    def test_adopted_local_branch_that_diverges_is_refused(self):
        with self.assertRaises(job.Refused):
            self._run_with({"local": "abc", "origin": "def"})

    def test_normal_job_still_branches_from_base(self):
        calls = self._run_with({}, adopted=False)
        worktree_add = [c for c in calls if c[:3] == ["git", "worktree", "add"]][0]
        self.assertIn("-b", worktree_add)
        self.assertEqual("origin/main", worktree_add[-1])


class BranchDeletionTests(unittest.TestCase):
    def test_adopted_branch_is_never_deleted_after_merge(self):
        with mock.patch.object(job, "run") as run:
            job.delete_merged_branch({"adopted": True, "branch": "feature/issue-41-design-exploration"})
        run.assert_not_called()

    def test_factory_branch_is_deleted_after_merge(self):
        with mock.patch.object(job, "run") as run:
            job.delete_merged_branch({"adopted": False, "branch": "factory/001-x"})
        run.assert_called_once_with(["git", "push", "origin", "--delete", "factory/001-x"], check=False)


class RejectAdoptedJobTests(unittest.TestCase):
    def test_rejecting_an_adopted_job_keeps_pr_and_branch(self):
        with tempfile.TemporaryDirectory() as tmp:
            jobs_dir = Path(tmp) / "jobs"
            d = jobs_dir / "001-design"
            d.mkdir(parents=True)
            (d / "rejection.md").write_text("REJECTED\n\nNot this direction.\n")
            j = {"id": "001-design", "issue": 41, "pr": 43, "pr_url": "u", "adopted": True,
                 "branch": "feature/issue-41-design-exploration", "worktree": str(Path(tmp) / "gone"),
                 "stage": "needs-human", "round": 1, "round_limit": 3}
            with mock.patch.object(job, "JOBS", jobs_dir), \
                 mock.patch.object(job, "comment") as comment, \
                 mock.patch.object(job, "label"), \
                 mock.patch.object(job, "gh") as gh, \
                 mock.patch.object(job, "run") as run:
                job.advance(j, "rejected")
        gh.assert_not_called()
        self.assertFalse(any("--delete" in c.args[0] for c in run.call_args_list))
        self.assertIn("stays open", comment.call_args.args[2])


class CreateAndAdoptTests(unittest.TestCase):
    def _issue(self, number, labels=("factory",), body=""):
        return {"number": number, "title": "Design exploration", "url": "u", "state": "OPEN",
                "labels": [{"name": n} for n in labels], "body": body,
                "author": {"login": "someone"}, "comments": []}

    def test_create_refuses_the_coordination_issue(self):
        with tempfile.TemporaryDirectory() as tmp, \
             mock.patch.object(job, "JOBS", Path(tmp) / "jobs"), \
             mock.patch.object(job, "all_jobs", return_value=[]), \
             mock.patch.object(job, "fetch_issue", return_value=self._issue(48)), \
             mock.patch.object(job, "gh_json", side_effect=fake_gh({("pr", "list"): []})):
            with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                job.cmd_create("48")

    def test_create_refuses_when_an_open_pr_already_closes_the_issue(self):
        issue = self._issue(41, body="**Depends on:** #40")
        routes = {("pr", "list"): [{"number": 43, "closingIssuesReferences": [{"number": 41}]}]}
        with tempfile.TemporaryDirectory() as tmp, \
             mock.patch.object(job, "JOBS", Path(tmp) / "jobs"), \
             mock.patch.object(job, "all_jobs", return_value=[]), \
             mock.patch.object(job, "fetch_issue", return_value=issue), \
             mock.patch.object(job, "issue_state", return_value="CLOSED"), \
             mock.patch.object(job, "gh_json", side_effect=fake_gh(routes)), \
             contextlib.redirect_stderr(io.StringIO()) as err:
            with self.assertRaises(SystemExit):
                job.cmd_create("41")
        self.assertIn("job adopt 41 43", err.getvalue())

    def test_adopt_creates_a_job_on_the_existing_branch(self):
        routes = {
            ("pr", "view"): PR43,
            ("pr", "list"): [PR43],
        }
        with tempfile.TemporaryDirectory() as tmp:
            jobs_dir = Path(tmp) / "jobs"
            with mock.patch.object(job, "JOBS", jobs_dir), \
                 mock.patch.object(job, "all_jobs", return_value=[]), \
                 mock.patch.object(job, "fetch_issue", return_value=self._issue(41, body="**Depends on:** #40")), \
                 mock.patch.object(job, "issue_state", return_value="CLOSED"), \
                 mock.patch.object(job, "gh_json", side_effect=fake_gh(routes)), \
                 mock.patch.object(job, "operator", return_value="lucaas27"), \
                 contextlib.redirect_stdout(io.StringIO()):
                job.cmd_adopt("41", "43")
            saved = json.loads(next(jobs_dir.glob("*/job.json")).read_text())
        self.assertEqual(43, saved["pr"])
        self.assertEqual("feature/issue-41-design-exploration", saved["branch"])
        self.assertTrue(saved["adopted"])
        self.assertEqual("intake", saved["stage"])
        self.assertEqual(41, saved["issue"])

    def test_adopt_refuses_an_issue_behind_a_manual_gate(self):
        routes = {("pr", "view"): PR43, ("pr", "list"): [PR43]}
        issue = self._issue(41, labels=("factory", "device-check"))
        with tempfile.TemporaryDirectory() as tmp, \
             mock.patch.object(job, "JOBS", Path(tmp) / "jobs"), \
             mock.patch.object(job, "all_jobs", return_value=[]), \
             mock.patch.object(job, "fetch_issue", return_value=issue), \
             mock.patch.object(job, "gh_json", side_effect=fake_gh(routes)), \
             contextlib.redirect_stderr(io.StringIO()) as err:
            with self.assertRaises(SystemExit):
                job.cmd_adopt("41", "43")
        self.assertIn("manual gate device-check", err.getvalue())

    def test_adopt_refuses_a_pr_that_does_not_close_the_issue(self):
        routes = {("pr", "view"): dict(PR43, closingIssuesReferences=[]), ("pr", "list"): [PR43]}
        with tempfile.TemporaryDirectory() as tmp, \
             mock.patch.object(job, "JOBS", Path(tmp) / "jobs"), \
             mock.patch.object(job, "all_jobs", return_value=[]), \
             mock.patch.object(job, "gh_json", side_effect=fake_gh(routes)), \
             contextlib.redirect_stderr(io.StringIO()):
            with self.assertRaises(SystemExit):
                job.cmd_adopt("41", "43")


class QueueTests(unittest.TestCase):
    def _queue_rows(self, issues, open_prs, states):
        routes = {
            ("issue", "list"): issues,
            ("pr", "list"): open_prs,
        }
        def gh_json(*args):
            if args[:2] == ("issue", "view"):
                return {"state": states[int(args[2])]}
            return fake_gh(routes)(*args)
        out = io.StringIO()
        with mock.patch.object(job, "all_jobs", return_value=[]), \
             mock.patch.object(job, "gh_json", side_effect=gh_json), \
             contextlib.redirect_stdout(out):
            job.cmd_queue()
        return {int(r.split("\t")[1]): r.split("\t") for r in out.getvalue().splitlines()}

    def test_queue_enforces_policy_and_prevents_duplicate_pr(self):
        def issue(n, labels=("factory",), body=""):
            return {"number": n, "title": f"Issue {n}", "labels": [{"name": l} for l in labels], "body": body}
        issues = [
            issue(48),
            issue(9, body="**Depends on:** #4"),
            issue(12, body="**Depends on:** #10"),
            issue(24, labels=("factory", "device-check"), body="**Depends on:** #17"),
            issue(41, body="**Depends on:** #40"),
            issue(28, body="**Depends on:** #14"),
        ]
        open_prs = [{"number": 43, "closingIssuesReferences": [{"number": 41}]}]
        states = {4: "CLOSED", 10: "CLOSED", 17: "CLOSED", 40: "CLOSED", 14: "OPEN"}
        with mock.patch.dict(job.CONFIG, {"held_issues": [9]}):
            rows = self._queue_rows(issues, open_prs, states)

        self.assertEqual("blocked", rows[48][0])
        self.assertIn("excluded", rows[48][4])
        self.assertEqual("blocked", rows[9][0])
        self.assertIn("on hold", rows[9][4])
        self.assertEqual("new", rows[12][0])
        self.assertEqual("blocked", rows[24][0])
        self.assertIn("manual gate device-check", rows[24][4])
        self.assertEqual("blocked", rows[41][0])
        self.assertIn("job adopt 41 43", rows[41][4])
        self.assertEqual("blocked", rows[28][0])
        self.assertIn("waiting on #14", rows[28][4])


if __name__ == "__main__":
    unittest.main()
