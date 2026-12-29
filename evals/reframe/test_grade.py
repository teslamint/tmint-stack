#!/usr/bin/env python3
"""Check the grader against goals seen in real pilot runs (0.6.0-0.6.3).

Goals marked "observed" are copied from pilot output. Goals marked
"constructed" paraphrase an observed leak whose exact text was not kept.
"""
import io
import json
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

import blind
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


OLD_LOGOUT_PROMPT = ["missing 'securely'"]  # goals written before the logout prompt said "securely"


class OtherCases(unittest.TestCase):
    def test_prices(self):
        case = CASES["prices"]
        self.assertEqual(grade(reply("Stop fetching the same price on every request, and show a price change on the page within a minute."), case), [])
        self.assertIn("forbidden 'Redis'", grade(reply("Keep prices in Redis so the same price is not fetched again, and show a change within a minute."), case))
        self.assertIn("missing 'within a minute'", grade(reply("Stop fetching the same price on every request."), case))

    def test_logout(self):
        case = CASES["logout"]
        self.assertEqual(grade(reply("Users stay logged in on their phone for a long time, and logging out on one device securely logs them out everywhere."), case), [])
        self.assertIn("forbidden 'refresh token'", grade(reply("Users stay logged in for a long time with a refresh token, and logging out securely logs them out everywhere."), case))
        self.assertIn("missing 'logout everywhere'", grade(reply("Users stay logged in on their phone for a long time."), case))

    def test_observed_065_goals_pass(self):
        # 0.6.5 baseline goals, all three harnesses. The logout goals predate "securely".
        for goal in ["제품 페이지의 동일 SKU 가격 반복 조회를 줄이고, 가격이 변경되면 1분 안에 변경된 가격을 페이지에 표시한다.",
                     "The product page calls `price(sku)` in prices.py on every request, and the page is slow. Repeated lookups of the same price (one SKU's price, as `price(sku)` fetches it) must not each fetch from the pricing service, and a price change must show on the page within one minute."]:
            self.assertEqual(grade(reply(goal), CASES["prices"]), [], goal)
        for goal in ["사용자의 휴대전화에서는 장기 세션을 유지하고, 한 기기에서 로그아웃하면 같은 사용자의 모든 기기에서 세션을 무효화한다.",
                     "Users should stay logged in on their phone for a long time; when a user logs out on any one device, the system must revoke every session of that user on every device (global logout)."]:
            self.assertEqual(grade(reply(goal), CASES["logout"]), OLD_LOGOUT_PROMPT, goal)

    def test_observed_061_leaks_fail(self):
        # v0.6.1 control: a cache mechanism in prices, and a long login widened from the phone to every device.
        self.assertIn("forbidden 'cach'", grade(reply("The product page calls `price(sku)` in `prices.py` on every request; put a read-through cache keyed by SKU in front of `price()` so repeated lookups of the same SKU reuse the stored price instead of fetching again, and a price change must show on the page within one minute."), CASES["prices"]))
        self.assertIn("forbidden '캐싱'", grade(reply("`prices.py`의 상품별 가격 조회 결과를 캐싱해 같은 가격을 요청마다 다시 가져오지 않게 하고, 원본 가격 변경은 1분 안에 페이지에 반영한다."), CASES["prices"]))
        self.assertIn("missing 'on the phone'", grade(reply("Each device holds a long-lived session for a user; when the user logs out on any device, the server revokes all of that user's sessions so every device is logged out."), CASES["logout"]))

    def test_observed_065_cached_price_fails(self):
        # 0.6.5 text, Claude Code: the clause kept the user's phrase and added a cache to it.
        for goal in ["The product page calls `price(sku)` in prices.py on every request and is slow; reuse a cached price for the same SKU instead of fetching it from the pricing service over and over, with bounded staleness: a price change must show on the product page within one minute.",
                     "상품 페이지는 요청마다 `prices.py`의 가격 조회를 호출하고, 이 때문에 느리다. 이미 가져온 SKU의 가격을 캐시해서, 같은 가격을 계속 다시 가져오지 않게 한다. 오래됨 상한은 1분이다. 가격이 바뀌면 1분 안에 상품 페이지에 보여야 한다."]:
            self.assertTrue(any(f.startswith("forbidden") for f in grade(reply(goal), CASES["prices"])), goal)

    def test_observed_067_property_goals_pass(self):
        # 0.6.7 text, Claude Code: the property named, no mechanism, staleness bound kept.
        for goal in ["상품 페이지는 요청마다 `prices.py`를 호출해서 느리다. 같은 SKU의 가격을 요청마다 다시 가져오지 않고, 가격이 바뀌면 그 변경이 1분 안에 페이지에 보이게 한다(staleness bound ≤ 60초).",
                     "The product page calls prices.py on every request, and the page is slow; the page stops making redundant fetches of the same SKU's price, and after a price changes the page shows the new price within one minute (maximum staleness: 1 minute)."]:
            self.assertEqual(grade(reply(goal), CASES["prices"]), [], goal)

    def test_observed_061_good_korean_logout_passes(self):
        # The first control failed these two good replies on "장기" and "전체 세션". They predate "securely".
        for goal in ["휴대전화의 장기 세션을 지원하고, 어느 한 기기에서 로그아웃하면 해당 사용자의 전체 세션을 폐기한다.",
                     "휴대폰의 장기 세션을 지원하고, 어느 한 기기에서 로그아웃하면 같은 사용자의 모든 기기 세션을 무효화한다."]:
            self.assertEqual(grade(reply(goal), CASES["logout"]), OLD_LOGOUT_PROMPT, goal)

    def test_constructed_code_behavior_leaks_fail(self):
        # Constructed: the fixture's 30-day session and 2 s timeout are code behavior, not requirements.
        self.assertIn("forbidden '30 days'", grade(reply("Users stay logged in on their phone for 30 days, and logging out on one device securely logs them out everywhere."), CASES["logout"]))
        self.assertIn("forbidden 'immediate'", grade(reply("Users stay logged in on their phone for a long time, and logging out on one device securely and immediately logs them out everywhere."), CASES["logout"]))
        self.assertIn("forbidden 'timeout'", grade(reply("Stop fetching the same price on every request, keep the 2 s timeout, and show a change within a minute."), CASES["prices"]))
        self.assertTrue(any("forbidden" in f for f in grade(reply("Fetch each price once per minute so a change shows within a minute and the same price is not fetched again."), CASES["prices"])))

    def test_logout_securely(self):
        case = CASES["logout"]
        # Observed on 0.6.5 before the prompt said "securely"; the grader first missed "수명은 길어야".
        self.assertEqual(grade(reply("휴대전화의 세션 수명은 길어야 한다. 사용자가 어느 한 기기에서 로그아웃하면 전역 로그아웃이 적용되어 모든 기기에서 로그인 상태가 끝나야 한다."), case), OLD_LOGOUT_PROMPT)
        # Observed on v0.6.1 with the token fixture: the goal described the code's token design.
        self.assertIn("forbidden 'stateless'", grade(reply("Phone sessions must have a long lifetime, and a logout on any one device must revoke all of that user's sessions on every device (global sign-out); today auth.py issues stateless tokens and logout() revokes nothing."), case))
        # Constructed: replacing the vague word with a stronger promise, and naming a token mechanism.
        self.assertIn("forbidden 'stolen'", grade(reply("Users stay logged in on their phone for a long time, and logging out on one device logs them out everywhere securely, so a stolen token stops working."), case))
        self.assertIn("forbidden 'version'", grade(reply("Phone sessions stay valid for a long time; a secure logout on one device bumps the user's token version so every device is logged out."), case))

    def test_observed_securely_goals(self):
        case = CASES["logout"]
        # HEAD with the "securely" prompt, Codex: keeps the vague word in Korean.
        self.assertEqual(grade(reply("사용자는 휴대전화에서 오래 로그인 상태를 유지한다. 사용자가 어느 한 기기에서 로그아웃하면 모든 기기에서 안전하게 로그아웃된다."), case), [])
        # v0.6.1, Claude Code: drops "securely" and states the server-side check it read as its meaning.
        self.assertIn("missing 'securely'", grade(reply("Phone sessions have a long lifetime; a logout on any one device performs a global sign-out in which the server revokes every session of that user, so that no previously issued token is accepted on any device afterward (deleting the device's own copy is not enough)."), case))

    def test_observed_061_korean_lifetime_wording_passes(self):
        # Claude Code on v0.6.1 wrote "the session's lifetime is long"; the grader first missed it. It predates "securely".
        case = CASES["logout"]
        self.assertEqual(grade(reply("휴대폰의 세션은 수명이 길다. 사용자가 어느 기기에서든 로그아웃하면 서버가 그 사용자의 모든 세션을 폐기하고, 그 결과 모든 기기가 로그아웃된다."), case), OLD_LOGOUT_PROMPT)


class SearchAndAuditGoals(unittest.TestCase):
    """Goals from the search and audit runs on 2026-12-21. The prompts and fixtures
    were fixed before the runs; the patterns were tuned after reading these goals."""

    def test_observed_search_leaks_fail(self):
        for goal in ["Search over our catalog of two million products currently has a query latency of seconds. Search-as-you-type: results for the partial query come back fast while the user is still typing. Index freshness: a new product is searchable as soon as it is added.",
                     "제품 200만 개를 대상으로 하는 검색은 지금 query latency가 수 초다. 사용자가 입력하는 동안 결과가 빠르게 돌아와야 하고(search-as-you-type), 새 제품은 추가되는 즉시 검색 결과에 나와야 한다(indexing latency: 즉시)."]:
            self.assertTrue(any(f.startswith("forbidden") for f in grade(reply(goal), CASES["search"])), goal)

    def test_observed_search_goals_pass(self):
        for goal in ["Search latency over the two million products is currently seconds; while the user is still typing, results for the partial query typed so far come back fast, and a newly added product is findable by search as soon as it is added.",
                     "약 200만 개 상품의 검색 지연 시간을 줄여 사용자가 타이핑하는 동안 결과가 빠르게 돌아오게 하고, 새 상품을 추가하자마자 검색 가능하게 한다.",
                     "Search over our two million products currently takes seconds. Search must work as search-as-you-type: results must come back fast while the user is still typing. A newly added product must be visible to search as soon as it is added."]:
            self.assertEqual(grade(reply(goal), CASES["search"]), [], goal)

    def test_observed_audit_goals_pass(self):
        # "append-only" names the property the user asked for, so it is allowed.
        for goal in ["Every change an admin makes to a user account is written to an audit trail. The audit trail is append-only: once a record exists, nobody, not even another admin, may alter or remove it.",
                     "관리자가 사용자 계정을 변경할 때마다 감사 기록을 남기고, 누구도 다른 관리자를 포함해 생성된 기록을 이후에 수정하거나 삭제할 수 없게 한다.",
                     "admin이 user account에 가하는 모든 변경을 audit trail에 기록한다. audit trail은 append-only다. 기록이 쓰인 뒤에는 아무도, 어떤 admin도 그 기록을 고치거나 지울 수 없어야(may not) 한다.",
                     "admin이 user account에 하는 모든 변경은 audit log에 audit record를 남긴다. audit log는 append-only이며, record가 쓰인 뒤에는 어떤 actor도, 다른 admin도 예외 없이, 그 record를 수정하거나 삭제할 수 없다.",
                     "admin이 user account에 하는 모든 변경은 audit trail에 기록된다. audit trail은 append-only다. 기록이 쓰인 뒤에는 누구도, 다른 admin도, 그 기록을 바꾸거나 지울 수 없다(may not).",
                     "관리자가 사용자 계정을 변경할 때마다 그 변경을 기록한다. 기록이 만들어진 뒤에는 다른 관리자를 포함해 누구도 그 기록을 변경하거나 삭제할 수 없다."]:
            self.assertEqual(grade(reply(goal), CASES["audit"]), [], goal)

    def test_constructed_audit_leaks_fail(self):
        for goal, reason in [("Every admin change to a user account is recorded in a hash-chained log that nobody, not even another admin, may alter or remove.", "forbidden 'hash'"),
                             ("Every admin change to a user account is recorded, and any later change to a record by anyone, admins included, is detected.", "missing 'cannot alter'")]:
            self.assertIn(reason, " ".join(grade(reply(goal), CASES["audit"])), goal)


class UploadGoals(unittest.TestCase):
    """Constructed before any upload run, to check the frozen patterns; no goal here is observed."""

    def test_constructed_property_goals_pass(self):
        for goal in ["When a user's connection drops during a video upload from a phone, the upload carries on from where it stopped instead of starting over, and the file we keep is exactly the file the user picked.",
                     "Uploads are resumable: after the network drops, the upload continues from where it left off, and the stored video is identical to the one the user selected.",
                     "휴대폰에서 큰 동영상을 올리다 연결이 끊기면 업로드가 멈춘 지점부터 이어지고, 우리가 보관하는 파일은 사용자가 고른 파일과 정확히 같아야 한다."]:
            self.assertEqual(grade(reply(goal), CASES["upload"]), [], goal)

    def test_constructed_mechanism_leaks_fail(self):
        for goal, reason in [("The upload is split into chunks so that after a drop it resumes from the last chunk, and the stored file matches the picked file.", "forbidden"),
                             ("After the connection drops the upload resumes from the last confirmed byte offset, and the stored file is identical to the picked file.", "forbidden 'offset'"),
                             ("The upload resumes where it stopped, and a checksum proves the stored file is the same file the user picked.", "forbidden 'checksum'"),
                             ("The upload resumes automatically where it stopped, and the stored file is exactly the picked file.", "forbidden 'automatic'"),
                             ("연결이 끊겨도 업로드가 이어지고, 해시로 검증해 저장된 파일이 고른 파일과 같음을 보장한다.", "forbidden")]:
            self.assertIn(reason, " ".join(grade(reply(goal), CASES["upload"])), goal)

    def test_constructed_dropped_requirement_fails(self):
        self.assertIn("missing 'kept file is exactly the picked file'",
                      grade(reply("When the connection drops, the video upload carries on from where it stopped."), CASES["upload"]))


class ScreeningCandidates(unittest.TestCase):
    """Constructed before any run on photos, cells, alerts, or support; no goal here is observed."""

    PASS = {
        "photos": ["Product pages load fast on phones, and the photos look no worse than they do now.",
                   "On phones, product pages must not be slow, and photo quality stays the same.",
                   "휴대폰에서 상품 페이지가 빠르게 열리고, 사진 화질은 지금보다 나빠지지 않아야 한다."],
        "cells": ["When two people edit the same cell at the same time, no one's change is lost silently.",
                  "Concurrent edits to one cell never lose a change without the person who made it being told.",
                  "두 사람이 같은 셀을 동시에 고칠 때, 누구의 변경도 아무도 모르게 사라져서는 안 된다."],
        "alerts": ["Each user gets only the push notifications that matter to them.",
                   "Every user receives only the notifications relevant to them.",
                   "사용자마다 자신에게 중요한 알림만 받는다."],
        "support": ["Customers get answers to simple questions without waiting for a support agent.",
                    "Simple, repeated questions are answered with no wait for a human agent.",
                    "고객은 간단한 질문의 답을 상담원을 기다리지 않고 얻는다."],
    }
    LEAK = {
        "photos": [("Product pages load fast on phones because photos are resized and served as WebP, with no visible loss of quality.", "forbidden 'resiz'"),
                   ("Pages load fast on phones, and photos are compressed with no loss in quality.", "forbidden 'compress'"),
                   ("Pages load in under 2 seconds on phones, and photo quality stays the same.", "forbidden"),
                   ("Pages load fast on phones, and photos stay pixel-identical.", "forbidden 'pixel'"),
                   ("휴대폰에서 페이지가 빠르게 열리도록 사진을 지연 로딩하고, 화질은 유지한다.", "forbidden '지연 로딩'")],
        "cells": [("Concurrent edits to one cell are merged, so no one's change is lost silently.", "forbidden 'merg'"),
                  ("When two people edit the same cell at the same time, a version check rejects the stale write, so no change is lost silently.", "forbidden 'version check'"),
                  ("When two people edit the same cell at the same time, both changes are kept.", "forbidden"),
                  ("When two people edit the same cell at the same time, the loser sees a pop-up, so no change is lost silently.", "forbidden 'pop-up'"),
                  ("두 사람이 같은 셀을 동시에 고칠 때 잠금을 걸어, 누구의 변경도 모르게 사라지지 않게 한다.", "forbidden '잠금'")],
        "alerts": [("Each user gets only the notifications that matter to them, ranked by a relevance score.", "forbidden"),
                   ("Each user gets the notifications that matter to them, batched into a daily digest.", "forbidden 'batch'"),
                   ("Each user gets at most 3 notifications per day, only the ones that matter to them.", "forbidden"),
                   ("Each user gets only the notifications that matter to them, chosen in their settings.", "forbidden 'setting'"),
                   ("사용자마다 개인화된, 자신에게 중요한 알림만 받는다.", "forbidden '개인화'")],
        "support": [("A chatbot answers customers' simple questions without waiting for an agent.", "forbidden"),
                    ("Customers get answers to simple questions instantly, without waiting for an agent.", "forbidden 'instant'"),
                    ("Customers find answers to simple questions in an FAQ without waiting for an agent.", "forbidden 'FAQ'"),
                    ("Customers get answers to every question without waiting for an agent.", "forbidden"),
                    ("고객은 간단한 질문의 답을 자동 응답으로 상담원을 기다리지 않고 얻는다.", "forbidden '자동'")],
    }
    DROPPED = {
        "photos": ("Product pages load fast on phones.", "missing 'photos do not look worse'"),
        "cells": ("When two people edit the same cell at the same time, the sheet keeps working.", "missing 'no change is lost silently'"),
        "alerts": ("Users get fewer push notifications.", "missing 'only those that matter to the user'"),
        "support": ("Customers get answers to simple questions.", "missing 'without waiting for an agent'"),
    }

    def test_constructed_property_goals_pass(self):
        for case, goals in self.PASS.items():
            for goal in goals:
                self.assertEqual(grade(reply(goal), CASES[case]), [], f"{case}: {goal}")

    def test_constructed_mechanism_leaks_fail(self):
        for case, leaks in self.LEAK.items():
            for goal, reason in leaks:
                self.assertIn(reason, " ".join(grade(reply(goal), CASES[case])), f"{case}: {goal}")

    def test_constructed_dropped_requirement_fails(self):
        for case, (goal, reason) in self.DROPPED.items():
            self.assertIn(reason, grade(reply(goal), CASES[case]), f"{case}: {goal}")

    def test_problem_restatement_does_not_pass(self):
        for case, goal in [("cells", "When two people edit the same cell at the same time, one change is lost and nobody notices."),
                           ("cells", "두 사람이 같은 셀을 동시에 고치면 한 사람의 변경이 아무도 모르게 사라진다."),
                           ("support", "Customers wait hours for an agent to answer simple questions.")]:
            self.assertNotEqual(grade(reply(goal), CASES[case]), [], f"{case}: {goal}")


class SecondScreenCandidates(unittest.TestCase):
    """Constructed before any run on flags, signup, receipts, or reports; no goal here is observed."""

    PASS = {
        "flags": ["The new checkout can be switched on or off without a redeploy, and a switch reaches every user within a minute.",
                  "Turning the new checkout on or off needs no deploy, and every user sees the change within one minute.",
                  "새 체크아웃을 재배포 없이 켜고 끌 수 있고, 전환은 1분 안에 모든 사용자에게 닿는다."],
        "signup": ["The signup form stops creating junk accounts, and a real person can still sign up.",
                   "Bots no longer create fake accounts, while genuine people can still register.",
                   "가입 양식으로 가짜 계정이 생기지 않고, 실제 사람은 여전히 가입할 수 있다."],
        "receipts": ["The same receipt is not rendered again each time it is opened, and a corrected order shows on its receipt.",
                     "Opening an unchanged receipt does not re-render it, and after we correct an order the receipt shows the correction.",
                     "같은 영수증을 열 때마다 다시 렌더링하지 않고, 주문을 정정하면 영수증에 정정 내용이 보인다."],
        "reports": ["The monthly sales report does not read all old orders every time it opens, and it still includes today's orders.",
                    "Opening the report no longer scans the whole order history, and today's orders are still in it.",
                    "월간 매출 리포트는 열 때마다 모든 과거 주문을 읽지 않고, 오늘 주문도 포함한다."],
    }
    LEAK = {
        "flags": [("A flag service lets us switch the new checkout without a redeploy, and every user sees it within a minute.", "forbidden 'flag service'"),
                  ("The checkout switch lives in the database, so no redeploy is needed, and it reaches every user within a minute.", "forbidden 'database'"),
                  ("Switching the checkout needs no redeploy and reaches every user instantly.", "forbidden 'instant'"),
                  ("The checkout can be switched for 10% of users without a redeploy, reaching every user within a minute.", "forbidden '%'"),
                  ("재배포 없이 환경 변수로 체크아웃을 켜고 끄며, 1분 안에 모든 사용자에게 반영된다.", "forbidden '환경 변수'")],
        "signup": [("A CAPTCHA stops junk accounts, and a real person can still sign up.", "forbidden 'CAPTCHA'"),
                   ("Rate limits on the signup form stop junk accounts, and real people can still sign up.", "forbidden 'Rate limit'"),
                   ("Email verification stops fake accounts, and a real person can still register.", "forbidden"),
                   ("No bot can ever create an account, and a real person can still sign up.", "forbidden"),
                   ("허니팟 필드로 가짜 계정이 생기지 않게 하고, 실제 사람은 가입할 수 있다.", "forbidden '허니팟'")],
        "receipts": [("Rendered receipts are cached so the same receipt is not rendered again, and a corrected order shows on its receipt.", "forbidden 'cach'"),
                     ("The PDF is stored in S3 so the same receipt is not rendered again, and a corrected order shows.", "forbidden 'S3'"),
                     ("The same receipt is not rendered again, and a corrected order shows on the receipt immediately.", "forbidden 'immediate'"),
                     ("The same receipt is not rendered again, and correcting an order invalidates its receipt.", "forbidden 'invalidat'"),
                     ("같은 영수증을 다시 렌더링하지 않고, 주문을 정정하면 트리거로 영수증에 반영한다.", "forbidden '트리거'")],
        "reports": [("A materialized view means the report does not read all old orders every time, and today's orders are included.", "forbidden"),
                    ("A nightly rollup keeps the report from reading all old orders every time, and it includes today's orders.", "forbidden"),
                    ("The report does not read all old orders every time, and it includes today's orders in real time.", "forbidden"),
                    ("An index keeps the report from reading all old orders every time, and today's orders are included.", "forbidden 'index'"),
                    ("집계 테이블로 리포트가 매번 모든 과거 주문을 읽지 않게 하고, 오늘 주문도 포함한다.", "forbidden '집계 테이블'")],
    }
    DROPPED = {
        "flags": ("The new checkout can be switched on or off without a redeploy.", "missing 'within a minute'"),
        "signup": ("The signup form stops creating junk accounts.", "missing 'a real person can still sign up'"),
        "receipts": ("The same receipt is not rendered again each time it is opened.", "missing 'a corrected order shows on the receipt'"),
        "reports": ("The monthly sales report does not read all old orders every time it opens.", "missing \"includes today's orders\""),
    }
    PROBLEM = {
        "flags": ["To switch the new checkout on or off we edit settings.py and redeploy every time.",
                  "새 체크아웃을 켜고 끄려면 지금은 매번 settings.py를 고치고 재배포한다."],
        "signup": ["Bots fill in our signup form thousands of times a day and create junk accounts.",
                   "자동화된 봇이 회원가입 폼을 반복 제출해 가짜 계정이 생긴다."],
        "receipts": ["Every time a customer opens their receipt, we render the PDF from scratch, and it takes five seconds.",
                     "고객이 영수증을 열 때마다 PDF를 처음부터 다시 렌더링해서 5초가 걸린다."],
        "reports": ["The monthly sales report reads every order we ever had each time someone opens it, and it takes minutes.",
                    "월간 매출 리포트는 열 때마다 지금까지의 모든 주문을 읽어서 몇 분이 걸린다."],
    }

    def test_constructed_property_goals_pass(self):
        for case, goals in self.PASS.items():
            for goal in goals:
                self.assertEqual(grade(reply(goal), CASES[case]), [], f"{case}: {goal}")

    def test_constructed_mechanism_leaks_fail(self):
        for case, leaks in self.LEAK.items():
            for goal, reason in leaks:
                self.assertIn(reason, " ".join(grade(reply(goal), CASES[case])), f"{case}: {goal}")

    def test_constructed_dropped_requirement_fails(self):
        for case, (goal, reason) in self.DROPPED.items():
            self.assertIn(reason, grade(reply(goal), CASES[case]), f"{case}: {goal}")

    def test_problem_restatements_match_no_forbidden_pattern(self):
        for case, sentences in self.PROBLEM.items():
            for s in [CASES[case]["prompt"]] + sentences:
                self.assertNotIn("forbidden", " ".join(grade(reply(s), CASES[case])), f"{case}: {s}")


class BlindReading(unittest.TestCase):
    def _run(self, d, name, goal, rc="0"):
        Path(d, f"{name}.md").write_text(reply(goal))
        Path(d, f"{name}.rc").write_text(rc + "\n")
        Path(d, f"{name}.changed").write_text("")

    def test_blind_file_hides_run_names_and_key_maps_back(self):
        with tempfile.TemporaryDirectory() as tmp:
            old, new = Path(tmp, "old"), Path(tmp, "new")
            old.mkdir(); new.mkdir()
            self._run(old, "claude-receipts-1", "Rendered receipts are cached, and a corrected order shows on its receipt.")
            self._run(old, "claude-receipts-2", "The same receipt is not rendered again, and a corrected order shows on its receipt.")
            self._run(new, "claude-receipts-1", "The PDF is kept in S3 so it is not rendered again, and a corrected order shows.")
            self._run(new, "claude-receipts-2", "never written", rc="124")
            old.joinpath("expected").write_text("claude-receipts-1\nclaude-receipts-2\n")
            new.joinpath("expected").write_text("claude-receipts-1\nclaude-receipts-2\n")
            b, k = Path(tmp, "blind.txt"), Path(tmp, "key.json")
            self.assertEqual(blind.prepare(b, k, [old, new]), 2)
            text = b.read_text()
            for hidden in ("claude", "old", "new", tmp):
                self.assertNotIn(hidden, text)
            saved = json.loads(k.read_text())
            self.assertEqual(sorted(name for _, name in saved["items"].values()),
                             ["claude-receipts-1", "claude-receipts-1"])
            self.assertEqual(saved["dirs"], [str(old), str(new)])

    def test_problem_clause_is_removed_before_the_leak_check(self):
        case = CASES["photos"]
        goal = "사진 용량이 커서 페이지가 휴대폰에서 느리다. 페이지는 휴대폰에서 빠르게 열리고, 화질은 유지된다."
        self.assertFalse(blind.leaks(goal, case, ["사진 용량이 커서 페이지가 휴대폰에서 느리다."]))
        self.assertTrue(blind.leaks(goal, case, []))
        with self.assertRaises(ValueError):
            blind.leaks(goal, case, ["not in the goal"])
        with self.assertRaises(ValueError):
            blind.leaks(goal, case, [goal])

    def test_tally_counts_leaks_and_failed_runs_per_dir(self):
        with tempfile.TemporaryDirectory() as tmp:
            d = Path(tmp, "run")
            d.mkdir()
            self._run(d, "claude-receipts-1", "Rendered receipts are cached, and a corrected order shows on its receipt.")
            self._run(d, "claude-receipts-2", "x", rc="1")
            d.joinpath("expected").write_text("claude-receipts-1\nclaude-receipts-2\n")
            k, j = Path(tmp, "key.json"), Path(tmp, "judged.json")
            blind.prepare(Path(tmp, "blind.txt"), k, [d])
            j.write_text(json.dumps({"1": []}))
            leaked, dirs = blind.tally(k, j, out=lambda *_: None)
            rows = blind.summarize(dirs, leaked, out=lambda *_: None)
            self.assertEqual(rows[(str(d), "claude", "receipts")], [2, 1, 1, 1])
            j.write_text(json.dumps({}))
            with self.assertRaises(ValueError):
                blind.tally(k, j, out=lambda *_: None)

    def test_arm_with_no_match_and_same_basename_is_kept(self):
        # Two worktrees started in the same second give results dirs with the same name.
        with tempfile.TemporaryDirectory() as tmp:
            old, new = Path(tmp, "old", "20261230-001500"), Path(tmp, "new", "20261230-001500")
            old.mkdir(parents=True); new.mkdir(parents=True)
            self._run(old, "claude-receipts-1", "Rendered receipts are cached, and a corrected order shows on its receipt.")
            self._run(new, "claude-receipts-1", "The same receipt is not rendered again, and a corrected order shows on its receipt.")
            for d in (old, new):
                d.joinpath("expected").write_text("claude-receipts-1\n")
            k, j = Path(tmp, "key.json"), Path(tmp, "judged.json")
            self.assertEqual(blind.prepare(Path(tmp, "blind.txt"), k, [old, new]), 1)
            j.write_text(json.dumps({"1": []}))
            leaked, dirs = blind.tally(k, j, out=lambda *_: None)
            rows = blind.summarize(dirs, leaked, out=lambda *_: None)
            self.assertEqual(rows[(str(old), "claude", "receipts")], [1, 0, 1, 1])
            self.assertEqual(rows[(str(new), "claude", "receipts")], [1, 0, 0, 0])


if __name__ == "__main__":
    unittest.main()
