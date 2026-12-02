"""The season pass (app/season.py) and the ten-case VIP (app/vip.py): rewards once, levels paid once, points from real play,
old VIPs keep what they bought. SQLite and PostgreSQL."""
import asyncio
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

import pytest
from sqlalchemy import select, update

from app import content, db, progress, season, shop, vip
from app.config import get_settings
from app.models import CaseProgress, Player, PlayerAvatar, PlayerTool, utcnow

from .conftest import new_player
from .test_difficulty_economy import balance, fund


@pytest.fixture(autouse=True)
def evening(monkeypatch):
    monkeypatch.setattr(content, "now_local", lambda: datetime(2026, 12, 5, 12, 0, tzinfo=ZoneInfo("Asia/Tehran")))


async def player(client, name, coins=0, **values):
    p = await new_player(client, name, aged=True)
    await fund(p["player_id"], coins)
    if values:
        await set_player(p, **values)
    return p


async def set_player(p, **values):
    async with db.SessionLocal() as s:
        await s.execute(update(Player).where(Player.id == p["player_id"]).values(**values))
        await s.commit()


async def give(p, points):
    async with db.SessionLocal() as s:
        await season.add(s, p["player_id"], points)
        await s.commit()


async def state(client, p):
    return (await client.get("/v1/pass", headers=p["headers"])).json()


async def claim(client, p, level, track, case_id=None):
    return await client.post("/v1/pass/claim", headers=p["headers"], json={"level": level, "track": track, "case_id": case_id})


def archive_ids():
    today = content.todays_case().id
    return [c.id for c in content.opened() if c.id != today]


def test_the_columns_are_the_ones_of_the_board():
    assert len(season.FREE) == len(season.PAID) == season.LEVELS == 10
    assert sum(r["value"] for r in season.PAID) == 4180
    assert [r["n"] for r in season.FREE if r["kind"] == "coins"] == [10, 10, 10, 20]


async def test_points_come_from_cases_missions_and_kikoja(client):
    p = await player(client, "sp-points")
    async with db.SessionLocal() as s:
        row = await s.get(Player, p["player_id"])
        gains = await progress.record(s, row, case_solved=1)
        await progress.mission_event(s, row, kikoja_solved=1)
        await s.commit()
    j = await state(client, p)
    assert j["points"] >= 60 and (j["points"] - 60) % 20 == 0 and j["points"] - 60 >= 20 * len(gains.missions_done)


async def test_a_free_reward_is_given_once_and_only_when_reached(client):
    p = await player(client, "sp-free")
    assert (await claim(client, p, 1, "free")).json()["detail"]["error"] == "level_not_reached"
    await give(p, 260)
    j = await state(client, p)
    assert (j["level"], j["in_level"], j["premium"]) == (2, 60, False)
    got = await asyncio.gather(*[claim(client, p, 2, "free") for _ in range(3)])
    assert [r.status_code for r in got] == [200, 200, 200] and await balance(p["player_id"]) == 10
    assert (await claim(client, p, 1, "paid")).status_code == 403
    assert (await claim(client, p, 1, "free")).status_code == 200
    async with db.SessionLocal() as s:
        row = await s.scalar(select(PlayerTool).where(PlayerTool.player_id == p["player_id"], PlayerTool.kind == "magnifier"))
    assert row.count == 1


async def test_the_paid_column_opens_with_the_pass_including_a_chosen_case_and_a_second_chance(client):
    p = await player(client, "sp-paid")
    await give(p, 1000)
    r = await client.post("/v1/purchases/verify", headers=p["headers"], json={"product_id": "season_pass", "purchase_token": "test-sp-paid"})
    assert r.json()["status"] == "granted"
    assert (await claim(client, p, 2, "paid")).status_code == 200
    first, second = archive_ids()[:2]
    assert (await claim(client, p, 4, "paid")).json()["detail"]["error"] == "choose_case"
    assert (await claim(client, p, 4, "paid", content.todays_case().id)).status_code == 422
    assert (await claim(client, p, 4, "paid", first)).status_code == 200
    assert (await claim(client, p, 8, "paid", first)).json()["detail"]["error"] == "already_open"
    assert (await claim(client, p, 9, "paid", second)).json()["detail"]["error"] == "not_lost"
    async with db.SessionLocal() as s:
        s.add(CaseProgress(player_id=p["player_id"], case_id=second, failed=True, attempts=3))
        await s.commit()
    assert (await claim(client, p, 9, "paid", second)).status_code == 200
    async with db.SessionLocal() as s:
        row = await s.scalar(select(CaseProgress).where(CaseProgress.player_id == p["player_id"], CaseProgress.case_id == second))
        assert (row.failed, row.attempts, row.unlocked, row.ranked) == (False, 0, True, False)
        assert await s.scalar(select(PlayerAvatar.how).where(PlayerAvatar.player_id == p["player_id"], PlayerAvatar.avatar_id == "frame_scroll")) == "pass"
    assert await balance(p["player_id"]) == 0


async def test_a_level_is_bought_once_for_sixty_coins(client):
    p = await player(client, "sp-buy", coins=100)
    body = {"level": 1}
    got = await asyncio.gather(*[client.post("/v1/pass/level", headers=p["headers"], json=body) for _ in range(3)])
    assert [r.status_code for r in got] == [200, 200, 200] and await balance(p["player_id"]) == 40
    assert (await client.post("/v1/pass/level", headers=p["headers"], json={"level": 5})).status_code == 409
    assert (await client.post("/v1/pass/level", headers=p["headers"], json={"level": 2})).status_code == 402
    assert (await state(client, p))["level"] == 1


async def test_nothing_is_earned_after_the_season_or_with_the_switch_off(client, monkeypatch):
    p = await player(client, "sp-off")
    monkeypatch.setattr(get_settings(), "season_pass_enabled", False)
    await give(p, 100)
    assert (await state(client, p))["points"] == 0 and (await claim(client, p, 1, "free")).status_code == 409
    monkeypatch.setattr(get_settings(), "season_pass_enabled", True)
    monkeypatch.setattr(content, "now_local", lambda: datetime(2026, 12, 22, 9, 0, tzinfo=ZoneInfo("Asia/Tehran")))
    await give(p, 100)
    assert (await state(client, p))["points"] == 0


async def test_a_new_vip_chooses_ten_archive_cases(client):
    p = await player(client, "vip-new", vip_until=utcnow() + timedelta(days=30))
    ids = archive_ids()[:11]
    assert (await client.get(f"/v1/cases/{ids[0]}", headers=p["headers"])).json()["detail"]["cost"] == 0
    for cid in ids[:9]:
        assert (await client.post(f"/v1/cases/{cid}/unlock", headers=p["headers"])).status_code == 200
    two = await asyncio.gather(*[client.post(f"/v1/cases/{cid}/unlock", headers=p["headers"]) for cid in ids[9:]])
    assert sorted(r.status_code for r in two) == [200, 402]                    # the eleventh costs coins
    o = (await client.get("/v1/shop/offers", headers=p["headers"])).json()
    assert o["vip"] == {"active": True, "full": False, "picks_left": 0, "picks": vip.PICKS}
    assert (await client.get(f"/v1/cases/{ids[0]}", headers=p["headers"])).status_code == 200
    await set_player(p, vip_until=utcnow() - timedelta(minutes=1))
    assert (await client.get(f"/v1/cases/{ids[0]}", headers=p["headers"])).status_code == 200     # a chosen case stays his


async def test_an_old_vip_and_an_old_build_keep_the_whole_archive(client):
    until = utcnow() + timedelta(days=3)
    p = await player(client, "vip-old", vip_until=until, vip_full_until=until)
    assert (await client.get(f"/v1/cases/{archive_ids()[0]}", headers=p["headers"])).status_code == 200
    for name, build, full in (("vip-b110", 110, True), ("vip-b111", vip.NEW_RULE_BUILD, False)):
        q = await player(client, name, client_build=build)
        await client.post("/v1/purchases/verify", headers=q["headers"], json={"product_id": "vip_monthly", "purchase_token": f"test-{name}"})
        o = (await client.get("/v1/shop/offers", headers=q["headers"])).json()["vip"]
        assert (o["full"], o["picks_left"]) == (full, 0 if full else vip.PICKS), name


async def test_a_running_vip_card_includes_the_paid_column(client):
    p = await player(client, "vip-pass", vip_until=utcnow() + timedelta(days=30))
    await give(p, 100)
    assert (await state(client, p))["premium"] is True
    assert (await claim(client, p, 1, "paid")).status_code == 200
    o = (await client.get("/v1/shop/offers", headers=p["headers"])).json()["season"]
    assert (o["owned"], o["available"]) == (True, False)
    await set_player(p, vip_until=utcnow() - timedelta(minutes=1))
    await give(p, 100)
    assert (await claim(client, p, 2, "paid")).status_code == 403
