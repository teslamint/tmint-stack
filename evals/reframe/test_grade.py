#!/usr/bin/env python3
"""Check the grader against goals seen in real pilot runs (0.6.0-0.6.3).

Goals marked "observed" are copied from pilot output. Goals marked
"constructed" paraphrase an observed leak whose exact text was not kept.
"""
import unittest

from grade import grade, load_cases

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


if __name__ == "__main__":
    unittest.main()
