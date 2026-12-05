"""«دوستان» and «هدیه به دوست» (app/friends.py, app/gifts.py): two-sided friendship with limits, the friends boards and
the comparison, and gifts that take coins once, open once and cannot be farmed with made-up accounts. SQLite and PostgreSQL."""
import asyncio
from datetime import datetime
from zoneinfo import ZoneInfo

import pytest
from sqlalchemy import func, select

from app import content, db, friends, gifts
from app.config import get_settings
from app.models import CaseProgress, FriendLink, Gift, Player, utcnow

from .conftest import new_player
from .test_difficulty_economy import balance, fund


@pytest.fixture(autouse=True)
def evening(monkeypatch):
    monkeypatch.setattr(content, "now_local", lambda: datetime(2026, 12, 5, 12, 0, tzinfo=ZoneInfo("Asia/Tehran")))


def old_cases():
    today = content.todays_case().id
    return [c for c in content.opened() if c.id != today]


async def player(client, name, coins=0, aged=True):
    p = await new_player(client, name, aged=aged)
    await fund(p["player_id"], coins)
    return p


async def solve(p, case_id, stars=3, seconds=100, daily=False):
    async with db.SessionLocal() as s:
        s.add(CaseProgress(player_id=p["player_id"], case_id=case_id, solved=True, stars=stars, seconds=seconds,
                           was_daily=daily, finished_at=utcnow()))
        await s.commit()


async def post(client, p, path, body=None):
    return await client.post(path, headers=p["headers"], json=body or {})


async def code_of(client, p):
    r = await client.get("/v1/friends", headers=p["headers"])
    assert r.status_code == 200, r.text
    return r.json()["code"]


async def befriend(client, a, b):
    assert (await post(client, a, "/v1/friends/request", {"code": await code_of(client, b)})).json()["status"] == "sent"
    assert (await post(client, b, f"/v1/friends/{a['player_id']}/accept")).status_code == 200


async def links(*ps):
    ids = [p["player_id"] for p in ps]
    async with db.SessionLocal() as s:
        return int(await s.scalar(select(func.count()).select_from(FriendLink).where(FriendLink.player_id.in_(ids))) or 0)


async def test_a_request_needs_the_other_sides_yes(client):
    a, b = await player(client, "fr-a"), await player(client, "fr-b")
    code = await code_of(client, b)
    assert code.startswith("KD-") and friends.parse_code(code.lower()) == code[3:]
    got = await asyncio.gather(*[post(client, a, "/v1/friends/request", {"code": code}) for _ in range(3)])
    assert {r.json()["status"] for r in got} == {"sent"} and await links(a, b) == 1
    # the asker cannot accept his own request
    assert (await post(client, a, f"/v1/friends/{b['player_id']}/accept")).status_code == 404
    inbox = (await client.get("/v1/friends", headers=b["headers"])).json()
    assert [r["pid"] for r in inbox["requests"]] == [a["player_id"]] and inbox["friends"] == 0
    r = await post(client, b, f"/v1/friends/{a['player_id']}/accept")
    assert r.json()["friends"] == 1 and r.json()["requests"] == [] and await links(a, b) == 2


async def test_both_asking_at_once_makes_one_friendship_and_reject_removes_the_request(client):
    a, b, c = [await player(client, f"fr-both-{i}") for i in range(3)]
    ca, cb = await code_of(client, a), await code_of(client, b)
    got = await asyncio.gather(post(client, a, "/v1/friends/request", {"code": cb}), post(client, b, "/v1/friends/request", {"code": ca}))
    assert sorted(r.json()["status"] for r in got) == ["accepted", "sent"] and await links(a, b) == 2
    await post(client, c, "/v1/friends/request", {"code": ca})
    assert (await post(client, a, f"/v1/friends/{c['player_id']}/reject")).status_code == 200
    assert await links(c) == 0


async def test_bad_codes_hidden_accounts_limits_and_the_switch(client, monkeypatch):
    a, b, c = [await player(client, f"fr-lim-{i}") for i in range(3)]
    r = await post(client, a, "/v1/friends/request", {"code": "KD-NOPE00"})
    assert r.status_code == 404 and r.json()["detail"] == "no_detective"
    assert (await post(client, a, "/v1/friends/request", {"code": await code_of(client, a)})).json()["detail"] == "own_code"
    async with db.SessionLocal() as s:
        (await s.get(Player, c["player_id"])).banned = True
        await s.commit()
    async with db.SessionLocal() as s:
        banned_code = (await s.get(Player, c["player_id"])).invite_code
    assert (await post(client, a, "/v1/friends/request", {"code": banned_code})).status_code == 404
    monkeypatch.setattr(friends, "MAX_OUTGOING", 0)
    assert (await post(client, a, "/v1/friends/request", {"code": await code_of(client, b)})).json()["detail"] == "request_limit"
    monkeypatch.setattr(friends, "MAX_OUTGOING", 20)
    monkeypatch.setattr(friends, "MAX_FRIENDS", 0)
    assert (await post(client, a, "/v1/friends/request", {"code": await code_of(client, b)})).json()["detail"] == "friend_limit"
    monkeypatch.setattr(get_settings(), "friends_enabled", False)
    assert (await client.get("/v1/friends", headers=a["headers"])).status_code == 503


async def test_the_friends_boards_and_the_comparison(client):
    me, fast, slow, idle, stranger = [await player(client, f"fr-board-{i}") for i in range(5)]
    for other in (fast, slow, idle):
        await befriend(client, me, other)
    today = content.todays_case().id
    await solve(fast, today, 3, 475, True)
    await solve(me, today, 2, 580, True)
    await solve(slow, today, 2, 680, True)
    await solve(stranger, today, 3, 10, True)
    r = (await client.get("/v1/leaderboard?period=daily&scope=friends", headers=me["headers"])).json()
    assert [(x["pid"], x["rank"]) for x in r["top"]] == [
        (fast["player_id"], 1), (me["player_id"], 2), (slow["player_id"], 3), (idle["player_id"], 0)]
    for period in ("weekly", "all"):
        res = await client.get(f"/v1/leaderboard?period={period}&scope=friends", headers=me["headers"])
        assert res.status_code == 200 and stranger["player_id"] not in {x["pid"] for x in res.json()["top"]}
    assert (await client.get("/v1/leaderboard/streaks?scope=friends", headers=me["headers"])).status_code == 200
    rows = (await client.get(f"/v1/friends/compare/{today}", headers=me["headers"])).json()["rows"]
    assert [(x["pid"], x["me"], x["behind"]) for x in rows] == [
        (fast["player_id"], False, False), (me["player_id"], True, False), (slow["player_id"], False, True)]
    # nobody sees times of a case he has not solved
    assert (await client.get(f"/v1/friends/compare/{today}", headers=idle["headers"])).status_code == 409


async def buy(client, p, case_id, rid, price):
    return await post(client, p, "/v1/gifts", {"case_id": case_id, "request_id": rid, "expected_price": price})


async def test_a_gift_is_paid_once_and_opens_once(client):
    case = old_cases()[0]
    price = gifts.price_of(case)
    sender, friend, other = await player(client, "gift-s", 1000), await player(client, "gift-f"), await player(client, "gift-o")
    r = await buy(client, sender, case.id, "request-0001", price)
    assert r.status_code == 409 and r.json()["detail"] == "gift_not_solved"
    await solve(sender, case.id)
    got = await asyncio.gather(*[buy(client, sender, case.id, f"request-000{i}", price) for i in (1, 1, 2)])
    assert all(x.status_code == 200 for x in got), [x.text for x in got]
    assert len({x.json()["code"] for x in got}) == 1 and await balance(sender["player_id"]) == 1000 - price
    code = got[0].json()["code"]
    assert (await client.get(f"/v1/gifts/quote?case_id={case.id}", headers=sender["headers"])).json()["code"] == code
    assert (await post(client, sender, "/v1/gifts/redeem", {"code": code})).json()["detail"] == "own_gift"
    a, b = await asyncio.gather(post(client, friend, "/v1/gifts/redeem", {"code": code}),
                                post(client, other, "/v1/gifts/redeem", {"code": code}))
    assert sorted([a.status_code, b.status_code]) == [200, 409]
    winner, loser = (friend, other) if a.status_code == 200 else (other, friend)
    assert (await post(client, winner, "/v1/gifts/redeem", {"code": code.lower()})).status_code == 200   # same answer again
    assert (await client.get(f"/v1/cases/{case.id}", headers=winner["headers"])).status_code == 200
    assert (await client.get(f"/v1/cases/{case.id}", headers=loser["headers"])).status_code == 402
    assert await balance(winner["player_id"]) == 0


async def test_gifts_cannot_be_farmed(client, monkeypatch):
    cases = old_cases()[:3]
    young = await player(client, "gift-young", 1000, aged=False)
    await solve(young, cases[0].id)
    assert (await buy(client, young, cases[0].id, "request-young", gifts.price_of(cases[0]))).json()["detail"] == "gift_new_account"
    s = await player(client, "gift-farm", 1000)
    for c in cases:
        await solve(s, c.id)
    assert (await buy(client, s, cases[0].id, "request-cheap", 1)).status_code == 409
    codes = [(await buy(client, s, c.id, f"request-farm{i}", gifts.price_of(c))).json()["code"] for i, c in enumerate(cases[:2])]
    monkeypatch.setattr(gifts, "SENDS_PER_DAY", 2)
    assert (await buy(client, s, cases[2].id, "request-farm9", gifts.price_of(cases[2]))).json()["detail"] == "gift_send_limit"
    same_phone = await player(client, "gift-farm")
    assert (await post(client, same_phone, "/v1/gifts/redeem", {"code": codes[0]})).json()["detail"] == "gift_same_phone"
    f = await player(client, "gift-farm-friend")
    monkeypatch.setattr(gifts, "RECEIVES_PER_WEEK", 1)
    assert (await post(client, f, "/v1/gifts/redeem", {"code": codes[0]})).status_code == 200
    assert (await post(client, f, "/v1/gifts/redeem", {"code": codes[1]})).json()["detail"] == "gift_receive_limit"
    poor = await player(client, "gift-poor", 5)
    await solve(poor, cases[0].id)
    assert (await buy(client, poor, cases[0].id, "request-poor1", gifts.price_of(cases[0]))).status_code == 402
    monkeypatch.setattr(get_settings(), "gifts_enabled", False)
    assert (await post(client, f, "/v1/gifts/redeem", {"code": codes[1]})).status_code == 503


async def test_tonights_gift_stays_ranked_and_open(client):
    today = content.todays_case()
    s, f = await player(client, "gift-night-s", 1000), await player(client, "gift-night-f")
    await solve(s, today.id, daily=True)
    code = (await buy(client, s, today.id, "request-night", gifts.price_of(today))).json()["code"]
    assert (await post(client, f, "/v1/gifts/redeem", {"code": code})).status_code == 200
    async with db.SessionLocal() as ses:
        p = await ses.scalar(select(CaseProgress).where(CaseProgress.player_id == f["player_id"]))
    assert p.gifted and not p.unlocked


async def test_deleting_an_account_removes_friend_rows_and_gifts(client):
    a, b = await player(client, "fr-del-a", 1000), await player(client, "fr-del-b")
    await befriend(client, a, b)
    await solve(a, old_cases()[0].id)
    await buy(client, a, old_cases()[0].id, "request-del01", gifts.price_of(old_cases()[0]))
    assert (await post(client, a, "/v1/me/delete")).status_code == 200
    assert await links(a, b) == 0
    async with db.SessionLocal() as s:
        assert await s.scalar(select(Gift.id).where(Gift.player_id == a["player_id"])) is None


def test_every_coming_night_has_its_teaser():
    plan = [x for x in content.notify_plan(days=10) if x["kind"] == "nightly"]
    assert plan and all(x["teaser"] and x["teaser"] != x["body"] for x in plan)
