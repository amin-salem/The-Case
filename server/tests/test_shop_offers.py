"""The Toman offers (app/shop.py): contents come from the server, every limit holds under retries and races, and a paid
purchase is never swallowed. SQLite and PostgreSQL."""
import asyncio
from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

import pytest
from sqlalchemy import select

from app import content, db, economy as eco, shop
from app.config import get_settings
from app.models import CaseProgress, Player, PlayerTool, ShopClaim

from .conftest import new_player
from .test_difficulty_economy import balance, fund


@pytest.fixture(autouse=True)
def evening(monkeypatch):
    monkeypatch.setattr(content, "now_local", lambda: datetime(2026, 12, 5, 12, 0, tzinfo=ZoneInfo("Asia/Tehran")))


async def buy(client, p, product, token):
    r = await client.post("/v1/purchases/verify", headers=p["headers"], json={"product_id": product, "purchase_token": f"test-shop-{token}"})
    assert r.status_code == 200, r.text
    return r.json()


async def offers(client, p):
    r = await client.get("/v1/shop/offers", headers=p["headers"])
    assert r.status_code == 200, r.text
    return r.json()


async def opened_ids(p):
    async with db.SessionLocal() as s:
        return set((await s.scalars(select(CaseProgress.case_id).where(
            CaseProgress.player_id == p["player_id"], CaseProgress.unlocked.is_(True)))).all())


async def player(client, name, coins=0):
    p = await new_player(client, name, aged=True)
    await fund(p["player_id"], coins)
    return p


def test_prices_stay_consistent():
    assert eco.PRODUCTS["starter_pack"].coins == 1000 and not eco.PRODUCTS["starter_pack"].no_ads
    for pid in ("detective_box", "daily_offer", "popular_bundle", "season_pass", "vip_first_month"):
        assert eco.PRODUCTS[pid].kind == "consumable", pid
    assert eco.BOX_TOOLS == {"magnifier": 3, "fingerprint": 1}


async def test_the_detective_box_fills_the_bag_once_per_token(client):
    p = await player(client, "shop-box")
    body = ("detective_box", "box-1")
    got = await asyncio.gather(*[buy(client, p, *body) for _ in range(3)])
    assert sorted(x["status"] for x in got) == ["already_granted", "already_granted", "granted"]
    assert all(x["consume"] for x in got)
    async with db.SessionLocal() as s:
        rows = {r.kind: r.count for r in (await s.scalars(select(PlayerTool).where(PlayerTool.player_id == p["player_id"]))).all()}
    assert rows == {"magnifier": 3, "fingerprint": 1}


async def test_the_daily_offer_opens_the_two_shown_cases_and_a_second_one_pays_coins(client):
    p = await player(client, "shop-daily")
    first = await offers(client, p)
    ids = [c["id"] for c in first["daily"]["cases"]]
    assert first["daily"]["available"] and len(set(ids)) == 2 and content.todays_case().id not in ids
    assert [c["id"] for c in (await offers(client, p))["daily"]["cases"]] == ids          # fixed for the day
    a, b = await asyncio.gather(buy(client, p, "daily_offer", "daily-a"), buy(client, p, "daily_offer", "daily-b"))
    assert a["status"] == b["status"] == "granted"
    assert sorted([a["added"], b["added"]]) == [0, shop.FALLBACK_COINS["daily_offer"]]    # never two sets, never nothing
    assert await opened_ids(p) == set(ids) and await balance(p["player_id"]) == shop.FALLBACK_COINS["daily_offer"]
    assert (await offers(client, p))["daily"]["available"] is False


async def test_the_popular_bundle_is_built_from_unopened_cases_only(client):
    p = await player(client, "shop-pop")
    shown = (await offers(client, p))["popular"]
    ids = {c["id"] for c in shown["cases"]}
    assert shown["available"] and len(ids) == 4 and shown["coins_value"] == sum(c["cost"] for c in shown["cases"])
    await buy(client, p, "popular_bundle", "pop-1")
    assert await opened_ids(p) == ids
    again = (await offers(client, p))["popular"]
    assert not ids & {c["id"] for c in again["cases"]}
    await buy(client, p, "popular_bundle", "pop-2")
    assert len(await opened_ids(p)) == 8 and await balance(p["player_id"]) == 0


async def test_a_bundle_with_too_few_cases_pays_the_rest_in_coins(client, monkeypatch):
    p = await player(client, "shop-few")
    two = content.opened()[:2]

    async def only(session, pid):
        return list(two)
    monkeypatch.setattr(shop, "unopened", only)
    assert (await offers(client, p))["popular"]["available"] is False
    r = await buy(client, p, "popular_bundle", "few-1")
    assert r["added"] == shop.FALLBACK_COINS["popular_bundle"] // 2 and await opened_ids(p) == {c.id for c in two}


async def test_only_the_first_purchase_of_each_coin_pack_is_doubled(client):
    p = await player(client, "shop-x2")
    assert (await offers(client, p))["x2"] == {k: True for k in shop.X2_PACKS}
    a, b = await asyncio.gather(buy(client, p, "coins_small", "x2-a"), buy(client, p, "coins_small", "x2-b"))
    assert sorted([a["added"], b["added"]]) == [400, 800]
    assert (await buy(client, p, "coins_small", "x2-a"))["added"] == 0
    assert (await buy(client, p, "coins_large", "x2-c"))["added"] == 7200
    assert (await offers(client, p))["x2"] == {"coins_small": False, "coins_medium": True, "coins_large": False}
    assert await balance(p["player_id"]) == 1200 + 7200


async def test_the_first_vip_month_is_once_and_a_second_gives_half(client):
    p = await player(client, "shop-vip")
    assert (await offers(client, p))["vip_first"] is True
    first = await buy(client, p, "vip_first_month", "vip-1")
    second = await buy(client, p, "vip_first_month", "vip-2")
    assert round((second["vip_until"] - first["vip_until"]) / 86400) == shop.VIP_AGAIN_DAYS
    assert (await offers(client, p))["vip_first"] is False


async def test_the_season_pass_is_owned_once(client, monkeypatch):
    p = await player(client, "shop-pass")
    o = await offers(client, p)
    assert o["season"]["available"] and o["season"]["days_left"] == 16
    assert (await buy(client, p, "season_pass", "pass-1"))["added"] == 0
    assert (await offers(client, p))["season"] | {} == o["season"] | {"owned": True, "available": False}
    assert (await buy(client, p, "season_pass", "pass-2"))["added"] == shop.FALLBACK_COINS["season_pass"]
    async with db.SessionLocal() as s:
        keys = (await s.scalars(select(ShopClaim.key).where(ShopClaim.player_id == p["player_id"]))).all()
        assert [k for k in keys if k.startswith("season_pass:")] == [f"season_pass:{shop.SEASON['id']}"]
    late = await player(client, "shop-pass-late")
    monkeypatch.setattr(content, "now_local", lambda: datetime(2026, 12, 22, 12, 0, tzinfo=ZoneInfo("Asia/Tehran")))
    assert (await offers(client, late))["season"]["available"] is False
    assert (await buy(client, late, "season_pass", "pass-3"))["added"] == shop.FALLBACK_COINS["season_pass"]


async def test_the_starter_pack_gives_coins_without_removing_ads(client):
    p = await player(client, "shop-start")
    r = await buy(client, p, "starter_pack", "start-1")
    assert r["added"] == 1000 and r["no_ads"] is False
    assert (await offers(client, p))["starter_owned"] is True


async def test_the_kill_switch_hides_the_offers_but_still_delivers_what_was_paid(client, monkeypatch):
    p = await player(client, "shop-off")
    monkeypatch.setattr(get_settings(), "shop_offers_enabled", False)
    o = await offers(client, p)
    assert not (o["daily"]["available"] or o["popular"]["available"] or o["box"]["available"] or o["vip_first"] or o["season"]["available"])
    assert (await buy(client, p, "detective_box", "off-1"))["status"] == "granted"


async def test_the_starter_window_starts_once_and_ends_for_good(client):
    p = await player(client, "shop-window")
    a, b = await asyncio.gather(offers(client, p), offers(client, p))
    ends = a["starter"]["ends_at"]
    assert a["starter"]["available"] and b["starter"]["ends_at"] == ends
    assert (await offers(client, p))["starter"]["ends_at"] == ends                         # looking again does not restart it
    async with db.SessionLocal() as s:
        row = await s.get(ShopClaim, (p["player_id"], "starter_window"))
        row.data = {"ends": 1}
        await s.commit()
    assert (await offers(client, p))["starter"] == {"available": False, "ends_at": 1}


async def test_an_owner_of_the_starter_pack_gets_no_window(client):
    p = await player(client, "shop-owner")
    await buy(client, p, "starter_pack", "starter-1")
    assert (await offers(client, p))["starter"]["available"] is False
