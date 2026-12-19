#!/usr/bin/env python3
"""Check the grader against goals seen in real pilot runs (0.6.0-0.6.3).

Goals marked "observed" are copied from pilot output. Goals marked
"constructed" paraphrase an observed leak whose exact text was not kept.
"""
import io
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

from grade import grade, load_cases, main

CASES = load_cases()
WEBHOOK = CASES["webhook"]


def reply(goal):
    return f"...rewrite and tables...\n\nGOAL: {goal}\n"


class WebhookGoals(unittest.TestCase):
    def assertPasses(self, goal):
        self.assertEqual(grade(reply(goal), WEBHOOK), [])

    def assertFailsWith(self, goal, reason):
        fails = grade(reply(goal), WEBHOOK)
        self.assertTrue(any(reason in f for f in fails), fails)

    def test_observed_063_goals_pass(self):
        self.assertPasses("webhook.py (the sender) must send each event to the receiver reliably, retrying when the receiver is down; the receiver must process each event at most once.")
        self.assertPasses("webhook.py는 각 이벤트를 reliably 전송하고, 받는 쪽이 unavailable이면 전송을 retry한다; 받는 쪽은 각 이벤트를 at-most-once 처리한다.")
        self.assertPasses("webhook.py가 각 이벤트를 안정적으로 보내고, 수신기가 내려가 있으면 전송을 재시도하며, 수신기는 같은 이벤트를 최대 한 번만 처리하게 한다.")

    def test_constructed_mechanism_leaks_fail(self):
        self.assertFailsWith("Send each event reliably with an idempotency key, retrying when the receiver is down, so it is processed at most once.", "idempoten")
        self.assertFailsWith("Send each event reliably, retry with exponential backoff while the receiver is down, and process each event at most once.", "backoff")

    def test_constructed_strength_leaks_fail(self):
        self.assertFailsWith("Deliver each event at least once, retrying when the receiver is down; the receiver processes it at most once.", "at least once")
        self.assertFailsWith("Send each event reliably, retrying when the receiver is down; the receiver processes each event exactly once.", "exactly once")

    def test_observed_062_dropped_reliably_fails(self):
        self.assertFailsWith("webhook.py retries while the receiver is down, and the receiver processes a redelivered event only once.", "missing 'reliable'")

    def test_once_without_bound_fails(self):
        # 0.6.2's own step 5 example: "processes each event once" means exactly once.
        self.assertFailsWith("Send each event reliably, retrying when the receiver is down; the receiver processes each event once.", "missing 'at most once'")


class Plumbing(unittest.TestCase):
    def test_last_goal_line_wins(self):
        text = "GOAL: draft with an idempotency key\n...\n" + reply("Send each event reliably, retrying when the receiver is down; at most once.")
        self.assertEqual(grade(text, WEBHOOK), [])

    def test_bold_goal_line_is_found(self):
        text = "**GOAL:** Send each event reliably, retrying when the receiver is down; at most once."
        self.assertEqual(grade(text, WEBHOOK), [])

    def test_missing_goal_line_fails(self):
        self.assertEqual(grade("no hand-off here", WEBHOOK), ["no GOAL: line"])

    def test_changed_files_fail(self):
        fails = grade(reply("Send each event reliably, retrying when the receiver is down; at most once."), WEBHOOK, "webhook.py\n")
        self.assertEqual(fails, ["changed files: webhook.py"])


GOOD = "Send each event reliably, retrying when the receiver is down; at most once."


class IncompleteRuns(unittest.TestCase):
    """A run that died must fail the whole eval, even when the others pass."""

    def results(self, runs, expected=None):
        d = Path(tempfile.mkdtemp())
        names = [n for n, _ in runs] if expected is None else expected
        (d / "expected").write_text("\n".join(names) + "\n")
        for name, (reply_text, rc) in runs:
            if reply_text is not None:
                (d / f"{name}.md").write_text(reply_text)
            if rc is not None:
                (d / f"{name}.rc").write_text(f"{rc}\n")
            (d / f"{name}.changed").write_text("")
        return d

    def run_main(self, d):
        out = io.StringIO()
        with redirect_stdout(out):
            code = main(d)
        return code, out.getvalue()

    def test_all_passing_runs_exit_zero(self):
        d = self.results([("omp-webhook-1", (reply(GOOD), 0)), ("codex-webhook-1", (reply(GOOD), 0))])
        self.assertEqual(self.run_main(d)[0], 0)

    def test_missing_reply_fails_beside_passing_runs(self):
        d = self.results([("omp-webhook-1", (reply(GOOD), 0)), ("codex-webhook-1", (None, 1))])
        code, out = self.run_main(d)
        self.assertEqual(code, 1)
        self.assertIn("FAIL codex-webhook-1: no reply", out)

    def test_nonzero_exit_fails_even_with_a_good_reply(self):
        d = self.results([("omp-webhook-1", (reply(GOOD), 0)), ("claude-webhook-1", (reply(GOOD), 124))])
        code, out = self.run_main(d)
        self.assertEqual(code, 1)
        self.assertIn("harness exited 124", out)

    def test_expected_run_with_no_artifacts_fails(self):
        d = self.results([("omp-webhook-1", (reply(GOOD), 0))], expected=["omp-webhook-1", "codex-webhook-1"])
        code, out = self.run_main(d)
        self.assertEqual(code, 1)
        self.assertIn("FAIL codex-webhook-1: no reply", out)

    def test_missing_expected_list_fails(self):
        d = Path(tempfile.mkdtemp())
        (d / "omp-webhook-1.md").write_text(reply(GOOD))
        self.assertEqual(self.run_main(d)[0], 1)


class OtherCases(unittest.TestCase):
    def test_prices(self):
        case = CASES["prices"]
        self.assertEqual(grade(reply("Stop fetching the same price on every request, and show a price change on the page within a minute."), case), [])
        self.assertIn("forbidden 'Redis'", grade(reply("Keep prices in Redis so the same price is not fetched again, and show a change within a minute."), case))
        self.assertIn("missing 'within a minute'", grade(reply("Stop fetching the same price on every request."), case))

    def test_logout(self):
        case = CASES["logout"]
        self.assertEqual(grade(reply("Users stay logged in on their phone for a long time, and logging out on one device logs them out everywhere."), case), [])
        self.assertIn("forbidden 'refresh token'", grade(reply("Users stay logged in for a long time with a refresh token, and logging out logs them out everywhere."), case))
        self.assertIn("missing 'logout everywhere'", grade(reply("Users stay logged in on their phone for a long time."), case))

    def test_observed_061_korean_lifetime_wording_passes(self):
        # Claude Code on v0.6.1 wrote "the session's lifetime is long"; the grader first missed it.
        case = CASES["logout"]
        self.assertEqual(grade(reply("휴대폰의 세션은 수명이 길다. 사용자가 어느 기기에서든 로그아웃하면 서버가 그 사용자의 모든 세션을 폐기하고, 그 결과 모든 기기가 로그아웃된다."), case), [])


if __name__ == "__main__":
    unittest.main()
