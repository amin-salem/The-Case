"""Monthly frames (Amin, 4 Dec 2026): the season pass gives the running month's frame as its last paid reward; a finished
month is sold for coins; the running month is never for sale. SQLite and PostgreSQL."""
import asyncio
from datetime import date, datetime
from zoneinfo import ZoneInfo

import pytest
from sqlalchemy import select

from app import avatars, content, db, economy as eco, season, shop
from app.models import PlayerAvatar

from .conftest import new_player
from .test_difficulty_economy import balance, fund
from .test_season_vip import claim, give


def at(y, m, d):
    return lambda: datetime(y, m, d, 12, 0, tzinfo=ZoneInfo("Asia/Tehran"))


@pytest.fixture(autouse=True)
def during_azar(monkeypatch):
    monkeypatch.setattr(content, "now_local", at(2026, 12, 5))


def frames_of(catalog):
    return {f["id"]: f for f in catalog["frames"]}


def test_month_calendar_matches_the_season_and_the_year_ends_on_nowruz_eve():
    assert avatars.month_last_day(1405, 9) == shop.SEASON["last_day"] == date(2026, 12, 21)
    assert avatars.month_last_day(1405, 12) == date(2027, 3, 20)      # the day before 1 Farvardin 1406
    assert avatars.month_last_day(1406, 1) == date(2027, 4, 20)
    assert avatars.month_last_day(1406, 12) == date(2028, 3, 19)
    assert shop.SEASON["frame"] == avatars.month_frame_id(1405, 9) == "frame_m140509"
    assert shop.SEASON["frame"] in avatars.BY_ID and season.PAID[9] == {"kind": "look", "id": "frame_m140509", "value": 1600}
    assert len(avatars.MONTH_FRAMES) == 16 and all(avatars.BY_ID[i].price == eco.MONTH_FRAME_PRICE for i in avatars.MONTH_FRAMES)
    assert avatars.BY_ID["frame_m140509"].title == "قاب آذر ۱۴۰۵"


async def test_the_running_month_is_hidden_and_not_for_sale(client):
    p = await new_player(client, "mf-running", aged=True)
    await fund(p["player_id"], 5000)
    cat = (await client.get("/v1/avatars", headers=p["headers"])).json()
    assert not [i for i in frames_of(cat) if i.startswith("frame_m1")]          # no month is over yet
    r = await client.post("/v1/avatars/frame_m140509/buy", headers=p["headers"])
    assert (r.status_code, r.json()["detail"]) == (422, "not_for_sale")
    assert await balance(p["player_id"]) == 5000


async def test_a_finished_month_is_sold_once_for_its_price(client, monkeypatch):
    monkeypatch.setattr(content, "now_local", at(2026, 12, 22))                   # 1 Dey 1405: Azar is over
    p = await new_player(client, "mf-sale", aged=True)
    await fund(p["player_id"], 5000)
    cat = (await client.get("/v1/avatars", headers=p["headers"])).json()
    row = frames_of(cat)["frame_m140509"]
    assert (row["how"], row["price"], row["owned"]) == ("shop", 1600, False)
    assert "frame_m140510" not in frames_of(cat)                                  # Dey is running: still hidden
    assert (await client.post("/v1/avatars/frame_m140509/buy", headers=p["headers"])).status_code == 200
    assert await balance(p["player_id"]) == 3400
    r = await client.post("/v1/avatars/frame_m140509/buy", headers=p["headers"])
    assert (r.status_code, r.json()["detail"]) == (409, "already_owned")
    assert await balance(p["player_id"]) == 3400
    ok = await client.patch("/v1/me", headers=p["headers"], json={"avatar_frame": "frame_m140509"})
    assert ok.status_code == 200 and ok.json()["avatar_frame"] == "frame_m140509"


async def test_two_simultaneous_buys_pay_once(client, monkeypatch):
    monkeypatch.setattr(content, "now_local", at(2026, 12, 22))
    p = await new_player(client, "mf-race", aged=True)
    await fund(p["player_id"], 5000)
    rs = await asyncio.gather(*[client.post("/v1/avatars/frame_m140509/buy", headers=p["headers"]) for _ in range(3)])
    assert sorted(r.status_code for r in rs).count(200) == 1
    assert await balance(p["player_id"]) == 3400


async def test_the_pass_gives_the_month_frame_at_level_ten_and_it_cannot_be_equipped_unowned(client):
    p = await new_player(client, "mf-pass", aged=True)
    await fund(p["player_id"], 0)
    bad = await client.patch("/v1/me", headers=p["headers"], json={"avatar_frame": "frame_m140509"})
    assert bad.status_code == 422                                                 # not owned
    await give(p, 1000)
    r = await client.post("/v1/purchases/verify", headers=p["headers"], json={"product_id": "season_pass", "purchase_token": "test-mf-pass"})
    assert r.json()["status"] == "granted"
    assert (await claim(client, p, 10, "paid")).status_code == 200
    async with db.SessionLocal() as s:
        how = await s.scalar(select(PlayerAvatar.how).where(PlayerAvatar.player_id == p["player_id"],
                                                            PlayerAvatar.avatar_id == "frame_m140509"))
    assert how == "pass"
    state = (await client.get("/v1/pass", headers=p["headers"])).json()
    assert state["frame"] == "frame_m140509" and state["levels"][9]["paid"]["id"] == "frame_m140509"
    cat = (await client.get("/v1/avatars", headers=p["headers"])).json()
    assert frames_of(cat)["frame_m140509"]["owned"]                               # owned frames are listed even in their own month
    again = await claim(client, p, 10, "paid")
    assert again.status_code == 200
    assert await balance(p["player_id"]) == 0
