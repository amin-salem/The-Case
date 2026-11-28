"""The preview sheet of a locked case (no spoilers, honest numbers) and the single tool sold in the shop."""
import asyncio
from datetime import timedelta

from sqlalchemy import select

from app import cache, content, db, picks, tools
from app.models import CaseProgress, CoinLog, Player

from .conftest import new_player
from .test_difficulty_economy import balance, fund


def _yesterday_is_archive(monkeypatch):
    c, tomorrow = content.by_id("c020"), content.by_id("c021")
    monkeypatch.setattr(content, "all_cases", lambda: (c, tomorrow))
    monkeypatch.setattr(content, "now_local", lambda: content.opens_at(tomorrow) + timedelta(hours=1))
    return c, tomorrow


async def _history(case_id: str, solved_seconds: list[int], failed: int):
    async with db.SessionLocal() as s:
        for i, sec in enumerate(solved_seconds + [0] * failed):
            player = Player(id=f"prev{case_id}{i:04d}", secret_hash="x", device_id=f"d-{case_id}-{i}", invite_code=f"V{case_id}{i:03d}", nickname=f"p{case_id}{i}")
            s.add(player)
            await s.flush()
            ok = i < len(solved_seconds)
            s.add(CaseProgress(player_id=player.id, case_id=case_id, solved=ok, failed=not ok, seconds=sec, ranked=True))
        await s.commit()


async def test_preview_of_a_locked_case_shows_no_spoiler_and_charges_nothing(client, monkeypatch):
    c, _ = _yesterday_is_archive(monkeypatch)
    p = await new_player(client, "preview-locked", aged=True)
    before = await balance(p["player_id"])
    assert (await client.get(f"/v1/cases/{c.id}", headers=p["headers"])).status_code == 402
    r = await client.get(f"/v1/cases/{c.id}/preview", headers=p["headers"])
    assert r.status_code == 200, r.text
    j = r.json()
    assert set(j) == {"id", "intro", "faces", "suspect_count", "evidence_count", "solve_rate", "typical_minutes"}
    assert j["intro"] == c.data["intro"]
    assert j["suspect_count"] == len(c.data["suspects"]) == len(j["faces"])
    assert j["evidence_count"] == len(c.data["evidence"])
    assert j["solve_rate"] is None and j["typical_minutes"] is None
    assert await balance(p["player_id"]) == before
    async with db.SessionLocal() as s:
        assert not (await s.scalars(select(CaseProgress).where(CaseProgress.player_id == p["player_id"]))).all()


async def test_preview_numbers_need_enough_detectives_and_use_the_median(client, monkeypatch):
    c, _ = _yesterday_is_archive(monkeypatch)
    p = await new_player(client, "preview-numbers", aged=True)
    n = picks.MIN_PLAYERS
    await _history(c.id, [600] * (n // 2) + [1020] + [7200] * (n // 2 - 1), failed=n // 2)
    cache.clear_all()
    j = (await client.get(f"/v1/cases/{c.id}/preview", headers=p["headers"])).json()
    assert j["solve_rate"] == round(n * 100 / (n + n // 2))
    assert j["typical_minutes"] == 17


async def test_preview_of_an_unopened_or_unknown_case_is_404(client, monkeypatch):
    _, tomorrow = _yesterday_is_archive(monkeypatch)
    monkeypatch.setattr(content, "now_local", lambda: content.opens_at(tomorrow) - timedelta(hours=1))
    p = await new_player(client, "preview-future", aged=True)
    assert (await client.get(f"/v1/cases/{tomorrow.id}/preview", headers=p["headers"])).status_code == 404
    assert (await client.get("/v1/cases/c999/preview", headers=p["headers"])).status_code == 404


async def _stock(pid, kind):
    async with db.SessionLocal() as s:
        return (await tools.stock(s, pid))[kind]["count"]


async def test_single_tool_is_paid_once_per_request(client):
    p = await new_player(client, "single-ok")
    await fund(p["player_id"], 200)
    body = {"kind": "camera", "request_id": "single-0001"}
    first = await client.post("/v1/tools/single", headers=p["headers"], json=body)
    assert first.status_code == 200, first.text
    again = await client.post("/v1/tools/single", headers=p["headers"], json=body)
    assert first.json()["granted"] is True and again.json()["granted"] is False
    assert await balance(p["player_id"]) == 100
    assert await _stock(p["player_id"], "camera") == 1
    async with db.SessionLocal() as s:
        rows = (await s.scalars(select(CoinLog).where(CoinLog.player_id == p["player_id"], CoinLog.reason == "tool_camera:single-0001"))).all()
        assert len(rows) == 1 and rows[0].amount == -100


async def test_single_tool_refuses_bad_input_and_empty_pockets(client):
    p = await new_player(client, "single-bad")
    await fund(p["player_id"], 20)
    url, h = "/v1/tools/single", p["headers"]
    assert (await client.post(url, headers=h, json={"kind": "gun", "request_id": "single-0002"})).status_code == 404
    assert (await client.post(url, headers=h, json={"kind": "camera", "request_id": "x"})).status_code == 422
    poor = await client.post(url, headers=h, json={"kind": "magnifier", "request_id": "single-0003"})
    assert poor.status_code == 402 and poor.json()["detail"]["need"] == 35
    assert await balance(p["player_id"]) == 20 and await _stock(p["player_id"], "magnifier") == 0


async def test_two_taps_at_once_pay_once(client):
    p = await new_player(client, "single-race")
    await fund(p["player_id"], 100)
    body = {"kind": "magnifier", "request_id": "single-0004"}
    a, b = await asyncio.gather(*[client.post("/v1/tools/single", headers=p["headers"], json=body) for _ in range(2)])
    assert sorted([a.json()["granted"], b.json()["granted"]]) == [False, True]
    assert await balance(p["player_id"]) == 65 and await _stock(p["player_id"], "magnifier") == 1


async def test_case_list_marks_an_opened_unfinished_case(client, monkeypatch):
    c, _ = _yesterday_is_archive(monkeypatch)
    p = await new_player(client, "preview-started", aged=True)

    async def row():
        cache.clear_all()
        return next(r for r in (await client.get("/v1/cases", headers=p["headers"])).json()["archive"] if r["id"] == c.id)

    assert (await row())["started"] is False
    await fund(p["player_id"], 1000)
    assert (await client.post(f"/v1/cases/{c.id}/unlock", headers=p["headers"])).status_code == 200
    assert (await client.get(f"/v1/cases/{c.id}", headers=p["headers"])).status_code == 200
    assert (await row())["started"] is True
