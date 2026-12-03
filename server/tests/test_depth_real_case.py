"""Diagnosis (Amin, 3 Dec 2026): a detective who opened every card and asked every suspect showed «مدرک ۳ · سؤال ۰».
Replays exactly what the app sends (ticks every 30 s with the whole lists, then the accusation with the lists) on a real
case, and reads the suspicious-solves report the admin panel shows."""
from datetime import timedelta

from sqlalchemy import select

from app import cheatreport, content, db
from app.models import CaseProgress

from .conftest import new_player
from .test_leak_defence import clock, night  # noqa: F401


async def test_full_investigation_is_stored_and_not_reported_as_low_depth(client, clock):
    c = content.by_id("c065")
    t0 = clock(night("c065"))
    p = await new_player(client, "depth-real", aged=True)
    assert (await client.get(f"/v1/cases/{c.id}", headers=p["headers"])).status_code == 200
    cards = [e["id"] for e in c.data["evidence"]]
    asks = [f"{s['id']}:{i}" for s in c.data["suspects"] for i in range(len(s["questions"]))]
    # the app: a tick every 30 s, each with everything so far
    for k in range(1, 6):
        clock(t0 + timedelta(seconds=30 * k))
        r = await client.post(f"/v1/cases/{c.id}/tick", headers=p["headers"], json={
            "seconds": 30, "cards": cards[:2 * k], "asks": asks[:4 * k]})
        assert r.status_code == 200, r.text
    r = await client.post(f"/v1/cases/{c.id}/accuse", headers=p["headers"], json={
        "suspect": c.culprit, "evidence": sorted(c.proof)[0], "extra_seconds": 10, "cards": cards, "asks": asks})
    assert r.status_code == 200, r.text
    j = r.json()
    print("DEPTH accuse answer", j.get("depth"), j.get("ranked"), j.get("unranked_reason"))
    async with db.SessionLocal() as s:
        row = (await s.execute(select(CaseProgress).where(CaseProgress.player_id == p["player_id"],
                                                          CaseProgress.case_id == c.id))).scalar_one()
        print("DEPTH stored", len(row.cards_opened or []), len(row.questions_asked or []), row.active_seconds)
        assert set(row.cards_opened) == set(cards)
        assert set(row.questions_asked) == set(asks)
        rep = await cheatreport.suspicious_solves(s)
    mine = [x for x in rep["low_depth"] if x["player_id"] == p["player_id"]]
    print("DEPTH report", mine, "rows read", rep["solves_read"])
    assert rep["solves_read"] >= 1
    # the test clock is not the server's real clock, so «active time» may be flagged; depth must never be
    assert [x for x in mine if x["why"] == "depth"] == []


async def test_depth_log_lines_tell_what_arrived(client, clock, caplog):
    """The diagnosis log (3 Dec 2026): one line per accusation and per changed/empty tick, never personal data, and a 422
    on tick/accuse leaves a line with field names only."""
    import logging
    c = content.by_id("c065")
    t0 = clock(night("c065"))
    p = await new_player(client, "depth-log", aged=True)
    assert (await client.get(f"/v1/cases/{c.id}", headers=p["headers"])).status_code == 200
    cards = [e["id"] for e in c.data["evidence"]]
    with caplog.at_level(logging.INFO, logger="cases"):
        clock(t0 + timedelta(seconds=30))
        assert (await client.post(f"/v1/cases/{c.id}/tick", headers=p["headers"],
                                  json={"seconds": 30, "cards": cards[:2], "asks": []})).status_code == 200   # changed -> line
        clock(t0 + timedelta(seconds=60))
        assert (await client.post(f"/v1/cases/{c.id}/tick", headers=p["headers"],
                                  json={"seconds": 30, "cards": cards[:2], "asks": []})).status_code == 200   # same -> no line
        clock(t0 + timedelta(seconds=90))
        bad = await client.post(f"/v1/cases/{c.id}/tick", headers=p["headers"], json={"seconds": -5, "cards": cards})
        assert bad.status_code == 422
        r = await client.post(f"/v1/cases/{c.id}/accuse", headers=p["headers"], json={
            "suspect": c.culprit, "evidence": sorted(c.proof)[0], "extra_seconds": 5, "cards": cards, "asks": []})
        assert r.status_code == 200, r.text
    lines = [m for m in caplog.messages if m.startswith("depth_report")]
    ticks = [m for m in lines if "kind=tick" in m and "refused" not in m]
    assert len(ticks) == 1 and "recv_cards=2" in ticks[0] and "stored_cards=2" in ticks[0]
    assert any("refused kind=tick status=422" in m and "seconds" in m for m in lines)
    acc = [m for m in lines if "kind=accuse" in m]
    assert len(acc) == 1 and f"stored_cards={len(cards)}" in acc[0]
    import re
    assert all(re.search(r"who=[0-9a-f]{8} ", m) for m in lines if "refused" not in m)
    assert not any("secret" in m or "token" in m for m in lines)
