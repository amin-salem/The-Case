"""«کی کجا؟» (app/kikoja.py, Amin 25 Nov 2026): hidden unless the config shows it, the answer never leaks before the puzzle is solved,
the proof needs the witness when the contradiction alone does not clear the other speaker, three mistakes fail the file, the
reward and the hint price are paid once, and every pooled puzzle really has one thief and only true statements besides his lie.
SQLite and PostgreSQL."""
import asyncio

import pytest
from sqlalchemy import delete

from datetime import date, timedelta

from app import db, kikoja
from app.models import ConfigValue, Event, KikojaRun
from app.services import remote_config
from .conftest import ADMIN, new_player
from .test_difficulty_economy import balance, fund


_REAL_DAY = kikoja.day
TEST_DAY = date(2026, 12, 10)   # inside the pool: day 12, so the archive has its full 7 days


@pytest.fixture(autouse=True)
def frozen_day(monkeypatch):
    """The puzzle of a day is fixed (FIRST_DAY + n), so a test must not depend on the real date: the pool ends 30 days after the first day."""
    monkeypatch.setattr(kikoja, "day", lambda dt=None: TEST_DAY)


@pytest.fixture(autouse=True)
async def clean():
    async def wipe():
        async with db.SessionLocal() as s:
            await s.execute(delete(ConfigValue).where(ConfigValue.key == "kikoja"))
            await s.execute(delete(KikojaRun))
            await s.execute(delete(Event).where(Event.name.like("kj_%")))
            await s.commit()
        remote_config.invalidate()
    await wipe()
    yield
    await wipe()


async def configure(client, audience="testers"):
    r = await client.put("/admin/config", headers=ADMIN, json={"values": {"kikoja": {"audience": audience}}})
    assert r.status_code == 200, r.text


async def make_tester(client, device, coins=500):
    p = await new_player(client, device, aged=True)
    r = await client.post(f"/admin/api/players/{p['player_id']}/tester", headers=ADMIN, json={"tester": True})
    assert r.status_code == 200, r.text
    await fund(p["player_id"], coins)
    return p


def good_accusation(level="easy"):
    """A complete accusation for today's puzzle of the level (the first accepted contradiction, the first witness set)."""
    pz = kikoja.today_puzzle(level)
    a = pz["answer"]
    con, wits = next(iter(a["cons"].items()))
    return pz, {"who": a["thief"], "lie": a["lie"], "con": con, "wit": wits[0] if wits else []}


def wrong_who(pz):
    return (pz["answer"]["thief"] + 1) % pz["n"]


def url(level, action=""):
    return f"/v1/kikoja/{level}" + (f"/{action}" if action else "")


# ---- the pool itself: a small independent solver (the page and the generator are JavaScript) ---------------------------------
def feasible(cons, n, T, nb, rooms, locks):
    for p in range(n):
        allow, any_ = {}, False
        for q, t, r, neg in cons:
            if q == p:
                any_ = True
                a = allow.setdefault(t, {"pos": set(), "neg": set()})
                a["neg" if neg else "pos"].add(r)
        if not any_:
            continue
        reach = None
        for t in range(T):
            a = allow.get(t)
            if a and len(a["pos"]) > 1:
                return False
            s = set(a["pos"]) if a and a["pos"] else set(rooms)
            if a:
                s -= a["neg"]
            if reach is not None:
                s = {r for r in s if any(r in nb[q] and not (q != r and (q, r, t - 1) in locks) for q in reach)}
            if not s:
                return False
            reach = s
    return True


def house_graph(pz):
    import json
    from pathlib import Path
    doors = json.loads((Path(kikoja.__file__).parent / "content" / "kikoja" / "houses.json").read_text(encoding="utf-8"))[pz["house"]]
    rooms = [r["id"] for r in doors["rooms"]]
    nb = {r: {r} for r in rooms}
    for a, b in doors["doors"]:
        nb[a].add(b)
        nb[b].add(a)
    locks = set()
    for a, b, t in pz["locks"]:
        locks.add((a, b, t))
        locks.add((b, a, t))
    return rooms, nb, locks


def candidate_ok(pz, x, rooms, nb, locks):
    cons = [c for s in pz["S"] if s["p"] != x for c in s["cons"]]
    cons.append([x, pz["k"], pz["target"], False])
    cons += [[q, pz["k"], pz["target"], True] for q in range(pz["n"]) if q != x]
    return feasible(cons, pz["n"], pz["T"], nb, rooms, locks)


def true_of(s, paths):
    return all((paths[p][t] == r) != neg for p, t, r, neg in s["cons"])


def test_every_pooled_puzzle_has_one_thief_and_one_lie():
    pool = kikoja.pool()
    assert {lv: [p['id'] for p in pool if p['level'] == lv] for lv in kikoja.LEVELS} == {
        lv: [f"{lv[0]}{i:03d}" for i in range(1, 31)] for lv in kikoja.LEVELS}      # 30 nights per level, in this order
    assert len({p['title'] for p in pool}) == len(pool)
    assert len({p['id'] for p in pool}) == len(pool)
    for pz in pool:
        rooms, nb, locks = house_graph(pz)
        a = pz["answer"]
        ok = [x for x in range(pz["n"]) if candidate_ok(pz, x, rooms, nb, locks)]
        assert ok == [a["thief"]], pz["id"]
        for s in pz["S"]:
            assert true_of(s, a["paths"]) == (s["id"] != a["lie"]), (pz["id"], s["id"])
        assert next(s for s in pz["S"] if s["id"] == a["lie"])["p"] == a["thief"]
        assert a["cons"], pz["id"]
        assert a["paths"][a["thief"]][pz["k"]] == pz["target"]
        assert sum(1 for p in a["paths"] if p[pz["k"]] == pz["target"]) == 1       # the thief was alone with it


def test_the_first_ten_puzzles_of_each_level_never_change():
    """Detectives have runs on these ids: a bigger pool only appends (tools/kikoja/generate.js)."""
    import hashlib
    import json
    first = [p for p in kikoja.pool() if int(p["id"][1:]) <= 10]
    digest = hashlib.sha256(json.dumps(first, ensure_ascii=False, sort_keys=True).encode()).hexdigest()
    assert len(first) == 30 and digest == "b1b9097f639fb7c4ee19010957d202767151897fa54c77aa431bd26e7df9b221"


# Day n of a level is pool[n-1] for ever: the first 17 nights (shipped 29 Nov 2026) are frozen, ids, order and every byte of content.
FROZEN_FIRST_17 = {
    "easy": "071335bbbc5d3f7cb17918d2c26dc016c23caa05ee22483000a03f108d30aeef",
    "medium": "d13a05015d09c8a72d3c10727cc55f51ac1c6395cc4c9d2901aa6b7fc48607fa",
    "hard": "7cca91704b2b00fe664b0ab7aa9588ac5d74ea39a45929d3d731f2796c2dcfe0",
}


def test_the_first_seventeen_days_of_each_level_are_frozen():
    import hashlib
    import json
    for lv in kikoja.LEVELS:
        first = kikoja.level_pool(lv)[:17]
        assert [p["id"] for p in first] == [f"{lv[0]}{i:03d}" for i in range(1, 18)]
        digest = hashlib.sha256(json.dumps(first, ensure_ascii=False, sort_keys=True).encode()).hexdigest()
        assert digest == FROZEN_FIRST_17[lv], lv


def test_the_pool_only_ever_grows_at_the_end_compared_with_main():
    """Whatever main has must be the beginning of each level here (append only). Skipped where origin/main is not fetched."""
    import json
    import subprocess
    try:
        r = subprocess.run(["git", "show", "origin/main:server/app/content/kikoja/puzzles.json"], cwd=kikoja.POOL.parent,
                           capture_output=True, check=False)
    except OSError:
        pytest.skip("no git here")
    if r.returncode != 0:
        pytest.skip("origin/main is not fetched in this checkout")
    main = json.loads(r.stdout.decode("utf-8"))
    for lv in kikoja.LEVELS:
        old = [p for p in main if p["level"] == lv]
        assert kikoja.level_pool(lv)[:len(old)] == old, lv


def test_no_night_is_repeated_and_the_new_nights_are_spread():
    import json
    pool = kikoja.pool()
    nights = {(p["story"], tuple(c[0] for c in p["cast"])) for p in pool}
    assert len(nights) == len(pool)
    assert len({json.dumps(p["S"], sort_keys=True) for p in pool}) == len(pool)
    assert len({p["story"] for p in pool}) == len(pool)
    for lv in kikoja.LEVELS:
        new = kikoja.level_pool(lv)[17:]
        thieves = [p["cast"][p["answer"]["thief"]][0] for p in new]
        roles = [p["cast"][p["answer"]["thief"]][1] for p in new]
        assert max(thieves.count(x) for x in thieves) <= 2 and max(roles.count(x) for x in roles) <= 3, lv
        assert all(a != b for a, b in zip(thieves, thieves[1:])), lv


def test_quality_of_the_later_nights():
    """From night 11 on the thief never just denies having been near the room; medium and hard always need a witness."""
    for lv in kikoja.LEVELS:
        for p in kikoja.level_pool(lv)[10:]:
            lie = next(s for s in p["S"] if s["id"] == p["answer"]["lie"])
            assert not (lie["kind"] == "never" and lie["r"] == p["target"]), p["id"]
            if lv != "easy":
                assert all(w for w in p["answer"]["cons"].values()), p["id"]
        for p in kikoja.level_pool(lv):
            a = p["answer"]
            assert a["thief"] in a["hints"]["pair"] and len(set(a["hints"]["pair"])) == 2, p["id"]
            assert 0 <= a["hints"]["time"] < p["T"], p["id"]


def test_the_last_night_is_day_thirty():
    for lv in kikoja.LEVELS:
        assert kikoja.puzzle_on(lv, date(2026, 12, 28))["id"] == f"{lv[0]}030"
        assert kikoja.puzzle_on(lv, date(2026, 12, 29)) is None


def test_every_accepted_proof_is_sound_and_leaks_nothing_wrong():
    for pz in kikoja.pool():
        rooms, nb, locks = house_graph(pz)
        a = pz["answer"]
        by = {s["id"]: s for s in pz["S"]}
        lie = by[a["lie"]]
        for con, wits in a["cons"].items():
            c = by[con]
            assert c["p"] != a["thief"]
            assert not feasible(lie["cons"] + c["cons"], pz["n"], pz["T"], nb, rooms, locks)
            for w in wits[:6]:
                cons = list(lie["cons"]) + [x for i in w for x in by[i]["cons"]]
                cons.append([c["p"], pz["k"], pz["target"], False])
                cons += [[q, pz["k"], pz["target"], True] for q in range(pz["n"]) if q != c["p"]]
                assert not feasible(cons, pz["n"], pz["T"], nb, rooms, locks), (pz["id"], con, w)
                assert all(by[i]["p"] != c["p"] for i in w)


def test_levels_have_the_agreed_shape_and_the_day_turns_at_nine_in_the_morning(monkeypatch):
    monkeypatch.setattr(kikoja, "day", _REAL_DAY)   # this test checks the real day rule with explicit moments
    from datetime import datetime
    from zoneinfo import ZoneInfo
    tz = ZoneInfo("Asia/Tehran")
    shape = {"easy": ("qolhak", 4, 4), "medium": ("qolhak", 5, 5), "hard": ("kashan", 6, 5)}
    for lv, (house, n, T) in shape.items():
        assert all((p["house"], p["n"], p["T"]) == (house, n, T) for p in kikoja.level_pool(lv)), lv
    assert kikoja.day(datetime(2026, 11, 26, 8, 59, tzinfo=tz)).isoformat() == "2026-11-25"
    assert kikoja.day(datetime(2026, 11, 26, 9, 0, tzinfo=tz)).isoformat() == "2026-11-26"
    assert kikoja.day(datetime(2026, 11, 26, 20, 59, tzinfo=tz)) == kikoja.day(datetime(2026, 11, 26, 21, 1, tzinfo=tz))   # 21:00 is NOT a turn
    assert kikoja.next_open(datetime(2026, 11, 26, 8, 0, tzinfo=tz)).isoformat().startswith("2026-11-26T09:00")
    assert kikoja.next_open(datetime(2026, 11, 26, 9, 0, tzinfo=tz)).isoformat().startswith("2026-11-27T09:00")
    # a week of days gives a week of different puzzles on every level (the real day rule, driven by the game clock)
    from datetime import timedelta
    for lv in kikoja.LEVELS:
        ids = []
        for d in range(7):
            gameclock_now = datetime(2026, 12, 1, 12, 0, tzinfo=tz) + timedelta(days=d)
            from app import gameclock
            gameclock.set_clock(lambda n=gameclock_now: n)
            try:
                ids.append(kikoja.today_puzzle(lv)["id"])
            finally:
                gameclock.set_clock(None)
        assert len(set(ids)) == 7, (lv, ids)


# ---- the game through the API --------------------------------------------------------------------------------------------------
async def test_hidden_from_players_who_are_not_testers_and_off_by_default(client):
    plain = await new_player(client, "kk-plain-1", aged=True)
    t = await make_tester(client, "kk-off-1")
    assert (await client.get("/v1/kikoja", headers=t["headers"])).json() == {"visible": False}   # off, even for testers
    await configure(client)
    assert (await client.get("/v1/kikoja", headers=plain["headers"])).json() == {"visible": False}
    for path in ("hint", "accuse", "reopen", "unlock"):
        r = await client.post(url("easy", path), headers=plain["headers"], json={"kind": "time", "who": 0, "lie": "s0", "con": "s1"})
        assert r.status_code == 404, path
    assert (await client.get(url("easy"), headers=plain["headers"])).status_code == 404
    assert (await client.get("/v1/kikoja/impossible", headers=t["headers"])).status_code == 422


async def test_a_tester_sees_three_tiles_and_the_free_puzzle_without_the_answer(client):
    await configure(client)
    t = await make_tester(client, "kk-view-1")
    j = (await client.get("/v1/kikoja", headers=t["headers"])).json()
    assert j["visible"] and [x["level"] for x in j["levels"]] == ["easy", "medium", "hard"] and j["next_at"]
    assert [(x["price"], x["open"]) for x in j["levels"]] == [(0, True), (30, False), (50, False)]
    assert "puzzle" not in str(j) and "answer" not in str(j) and "paths" not in str(j)
    e = (await client.get(url("easy"), headers=t["headers"])).json()
    assert e["puzzle"]["S"] and "answer" not in e["puzzle"] and "reveal" not in e and "paths" not in str(e)
    assert e["run"] == {"mistakes": 0, "hints": [], "reopened": False, "solved": False, "failed": False, "stars": 0, "secs": 0, "paid": 0}
    await configure(client, "all")
    plain = await new_player(client, "kk-all-1", aged=True)
    assert (await client.get("/v1/kikoja", headers=plain["headers"])).json()["visible"] is True


async def test_a_paid_level_stays_closed_until_unlocked_and_never_leaks(client):
    await configure(client)
    t = await make_tester(client, "kk-lock-1")
    for lv in ("medium", "hard"):
        j = (await client.get(url(lv), headers=t["headers"])).json()
        assert j["open"] is False and "puzzle" not in j and "run" not in j and "S" not in str(j) and j["price"] == kikoja.UNLOCK[lv]
        for action, body in (("hint", {"kind": "time"}), ("accuse", {"who": 0, "lie": "s0", "con": "s1"}), ("reopen", None)):
            r = await client.post(url(lv, action), headers=t["headers"], json=body)
            assert r.status_code == 403 and r.json()["detail"]["error"] == "locked", (lv, action)
    assert await balance(t["player_id"]) == 500


async def test_unlock_takes_the_coins_once_even_with_retries_and_races(client):
    await configure(client)
    t = await make_tester(client, "kk-unl-1")
    r = await client.post(url("medium", "unlock"), headers=t["headers"])
    j = r.json()
    assert r.status_code == 200 and j["open"] is True and j["puzzle"]["S"] and "answer" not in j["puzzle"]
    assert await balance(t["player_id"]) == 500 - kikoja.UNLOCK["medium"]
    again = await asyncio.gather(*[client.post(url("medium", "unlock"), headers=t["headers"]) for _ in range(3)])
    assert [x.status_code for x in again] == [200, 200, 200]
    assert await balance(t["player_id"]) == 500 - kikoja.UNLOCK["medium"]
    hard = await asyncio.gather(*[client.post(url("hard", "unlock"), headers=t["headers"]) for _ in range(3)])
    assert [x.status_code for x in hard] == [200, 200, 200]
    assert await balance(t["player_id"]) == 500 - kikoja.UNLOCK["medium"] - kikoja.UNLOCK["hard"]
    tiles = (await client.get("/v1/kikoja", headers=t["headers"])).json()["levels"]
    assert [x["open"] for x in tiles] == [True, True, True]


async def test_unlock_needs_coins_and_the_free_level_costs_nothing(client):
    await configure(client)
    t = await make_tester(client, "kk-unl-2", coins=20)
    r = await client.post(url("medium", "unlock"), headers=t["headers"])
    assert r.status_code == 402 and await balance(t["player_id"]) == 20
    assert (await client.get(url("medium"), headers=t["headers"])).json()["open"] is False
    r = await client.post(url("easy", "unlock"), headers=t["headers"])
    assert r.status_code == 200 and await balance(t["player_id"]) == 20


async def test_a_paid_level_wins_stars_but_never_pays_coins(client):
    await configure(client)
    t = await make_tester(client, "kk-paid-1")
    await client.post(url("hard", "unlock"), headers=t["headers"])
    pz, ok = good_accusation("hard")
    j = (await client.post(url("hard", "accuse"), headers=t["headers"], json=ok | {"secs": 200})).json()
    assert j["ok"] and j["run"]["stars"] == 3 and j["run"]["paid"] == 0 and j["reveal"]["thief"] == pz["answer"]["thief"]
    assert await balance(t["player_id"]) == 500 - kikoja.UNLOCK["hard"]
    tiles = (await client.get("/v1/kikoja", headers=t["headers"])).json()["levels"]
    assert tiles[2]["solved"] is True and tiles[2]["stars"] == 3 and tiles[0]["solved"] is False


async def test_wrong_accusations_say_the_step_and_three_fail_the_file(client):
    await configure(client)
    t = await make_tester(client, "kk-fail-1")
    pz, ok = good_accusation()
    r = await client.post(url("easy", "accuse"), headers=t["headers"], json=ok | {"who": wrong_who(pz)})
    j = r.json()
    assert r.status_code == 200 and j["ok"] is False and j["step"] == "who" and j["run"]["mistakes"] == 1
    r = await client.post(url("easy", "accuse"), headers=t["headers"], json=ok | {"lie": next(s["id"] for s in pz["S"] if s["id"] != ok["lie"])})
    assert r.json()["step"] == "lie" and r.json()["run"]["mistakes"] == 2
    r = await client.post(url("easy", "accuse"), headers=t["headers"], json=ok | {"con": "zz"})
    j = r.json()
    assert j["step"] == "con" and j["run"]["failed"] is True and "reveal" not in j and "paths" not in str(j)
    r = await client.post(url("easy", "accuse"), headers=t["headers"], json=ok)
    assert r.status_code == 409 and r.json()["detail"]["error"] == "failed"


async def test_reopen_costs_once_and_the_win_is_worth_one_star_and_no_reward(client):
    await configure(client)
    t = await make_tester(client, "kk-reopen-1")
    pz, ok = good_accusation()
    for _ in range(3):
        await client.post(url("easy", "accuse"), headers=t["headers"], json=ok | {"who": wrong_who(pz)})
    assert (await client.post(url("easy", "reopen"), headers=t["headers"])).status_code == 200
    assert await balance(t["player_id"]) == 500 - kikoja.PRICES["reopen"]
    again = await client.post(url("easy", "reopen"), headers=t["headers"])
    assert again.status_code == 409 and again.json()["detail"]["error"] == "not_failed"
    j = (await client.post(url("easy", "accuse"), headers=t["headers"], json=ok)).json()
    assert j["ok"] and j["run"]["stars"] == 1 and j["run"]["paid"] == 0
    assert await balance(t["player_id"]) == 500 - kikoja.PRICES["reopen"]


async def test_clean_win_of_the_free_level_pays_five_coins_once_and_reveals_the_answer(client):
    await configure(client)
    t = await make_tester(client, "kk-win-1")
    pz, ok = good_accusation()
    j = (await client.post(url("easy", "accuse"), headers=t["headers"], json=ok | {"secs": 95})).json()
    assert j["ok"] and j["run"]["stars"] == 3 and j["run"]["secs"] == 95 and j["run"]["paid"] == kikoja.REWARD
    assert j["reveal"]["thief"] == pz["answer"]["thief"] and j["reveal"]["paths"] == pz["answer"]["paths"]
    assert await balance(t["player_id"]) == 500 + kikoja.REWARD
    again = await client.post(url("easy", "accuse"), headers=t["headers"], json=ok)
    assert again.status_code == 409 and again.json()["detail"]["error"] == "already_solved"
    assert await balance(t["player_id"]) == 500 + kikoja.REWARD
    j = (await client.get(url("easy"), headers=t["headers"])).json()
    assert j["run"]["solved"] and j["reveal"]["thief"] == pz["answer"]["thief"]


async def test_two_simultaneous_correct_accusations_pay_once(client):
    await configure(client)
    t = await make_tester(client, "kk-race-1")
    _, ok = good_accusation()
    a, b = await asyncio.gather(client.post(url("easy", "accuse"), headers=t["headers"], json=ok),
                                client.post(url("easy", "accuse"), headers=t["headers"], json=ok))
    assert sorted([a.status_code, b.status_code]) == [200, 409]
    assert await balance(t["player_id"]) == 500 + kikoja.REWARD


async def test_witness_is_required_when_the_contradiction_alone_does_not_clear_the_speaker(client, monkeypatch):
    await configure(client)
    t = await make_tester(client, "kk-wit-1")
    pz = next(p for p in kikoja.level_pool("easy") if any(w for w in p["answer"]["cons"].values()))
    monkeypatch.setattr(kikoja, "today_puzzle", lambda level="easy", back=0: pz)
    a = pz["answer"]
    con = next((c for c, w in a["cons"].items() if w), None)
    base = {"who": a["thief"], "lie": a["lie"], "con": con}
    j = (await client.post(url("easy", "accuse"), headers=t["headers"], json=base | {"wit": []})).json()
    assert j["ok"] is False and j["step"] == "wit"
    bad = next(s["id"] for s in pz["S"] if [s["id"]] not in a["cons"][con] and s["id"] not in (a["lie"], con))
    j = (await client.post(url("easy", "accuse"), headers=t["headers"], json=base | {"wit": [bad]})).json()
    assert j["ok"] is False and j["step"] == "wit" and j["run"]["mistakes"] == 2
    j = (await client.post(url("easy", "accuse"), headers=t["headers"], json=base | {"wit": a["cons"][con][0]})).json()
    assert j["ok"] is True and j["run"]["stars"] == 1 and j["run"]["paid"] == 0       # two mistakes: one star, no reward


async def test_hint_is_paid_once_and_costs_a_star(client):
    await configure(client)
    t = await make_tester(client, "kk-hint-1")
    r = await client.post(url("easy", "hint"), headers=t["headers"], json={"kind": "time"})
    assert r.status_code == 200 and r.json()["hint_data"]["time"] == kikoja.today_puzzle("easy")["answer"]["hints"]["time"]
    again = await client.post(url("easy", "hint"), headers=t["headers"], json={"kind": "time"})
    assert again.status_code == 200
    assert await balance(t["player_id"]) == 500 - kikoja.PRICES["time"]
    two = await asyncio.gather(*[client.post(url("easy", "hint"), headers=t["headers"], json={"kind": "pair"}) for _ in range(2)])
    assert [x.status_code for x in two] == [200, 200]
    assert await balance(t["player_id"]) == 500 - kikoja.PRICES["time"] - kikoja.PRICES["pair"]
    _, ok = good_accusation()
    j = (await client.post(url("easy", "accuse"), headers=t["headers"], json=ok)).json()
    assert j["ok"] and j["run"]["stars"] == 2 and j["run"]["paid"] == 0


async def test_hint_needs_coins(client):
    await configure(client)
    t = await make_tester(client, "kk-poor-1", coins=10)
    r = await client.post(url("easy", "hint"), headers=t["headers"], json={"kind": "pair"})
    assert r.status_code == 402 and await balance(t["player_id"]) == 10


async def test_bad_input_is_refused(client):
    await configure(client)
    t = await make_tester(client, "kk-bad-1")
    for body in ({"who": 99, "lie": "s0", "con": "s1"}, {"who": 0, "lie": "x" * 40, "con": "s1"},
                 {"who": 0, "lie": "s0", "con": "s1", "wit": ["a", "b", "c"]}, {"who": -1, "lie": "s0", "con": "s1"}):
        assert (await client.post(url("easy", "accuse"), headers=t["headers"], json=body)).status_code == 422


async def test_admin_numbers_count_levels_and_unlocks(client):
    await configure(client)
    before = (await client.get("/admin/api/kikoja", headers=ADMIN)).json()["stats"]["coins_unlock"]   # the coin ledger keeps other tests' unlocks
    t = await make_tester(client, "kk-adm-1")
    await client.post(url("medium", "unlock"), headers=t["headers"])
    _, ok = good_accusation()
    await client.post(url("easy", "accuse"), headers=t["headers"], json=ok)
    j = (await client.get("/admin/api/kikoja", headers=ADMIN)).json()
    st = j["stats"]
    assert st["by_level"]["easy"]["solved"] == 1 and st["by_level"]["medium"]["unlocked"] == 1 and st["coins_unlock"] - before == 30
    assert st["by_level"]["hard"]["puzzles"] == 30 and st["by_level"]["hard"]["today"].startswith("h")


# ---- the archive (Amin, 25 Nov 2026): the last 7 days, same rules, no coins back for the free level -----------------------------------
def test_the_archive_never_reaches_today_and_its_days_are_all_different():
    for lv in kikoja.LEVELS:
        ids = [kikoja.today_puzzle(lv, b)["id"] for b in range(0, kikoja.ARCHIVE_DAYS + 1)]
        assert len(set(ids)) == kikoja.ARCHIVE_DAYS + 1, (lv, ids)   # room for more days later: the pool must stay bigger than the archive


async def test_archive_lists_seven_days_of_three_tiles_without_statements(client):
    await configure(client)
    t = await make_tester(client, "kk-arc-1")
    j = (await client.get("/v1/kikoja/archive", headers=t["headers"])).json()
    assert j["visible"] and j["total"] == 21 and j["solved"] == 0 and [d["back"] for d in j["days"]] == list(range(1, 8))
    assert all([x["level"] for x in d["levels"]] == ["easy", "medium", "hard"] for d in j["days"])
    assert [(x["price"], x["open"]) for x in j["days"][0]["levels"]] == [(0, True), (30, False), (50, False)]
    assert "puzzle" not in str(j) and "answer" not in str(j) and "paths" not in str(j)
    plain = await new_player(client, "kk-arc-2", aged=True)
    assert (await client.get("/v1/kikoja/archive", headers=plain["headers"])).json() == {"visible": False}
    assert (await client.get("/v1/kikoja/easy?back=8", headers=t["headers"])).status_code == 422


async def test_an_old_free_puzzle_is_played_for_plaques_and_pays_no_coins(client):
    await configure(client)
    t = await make_tester(client, "kk-arc-3")
    pz = kikoja.today_puzzle("easy", 2)
    e = (await client.get(url("easy") + "?back=2", headers=t["headers"])).json()
    assert e["id"] == pz["id"] and pz["id"] != kikoja.today_puzzle("easy")["id"]
    a = pz["answer"]
    con, wits = next(iter(a["cons"].items()))
    before = (await client.get("/v1/kikoja", headers=t["headers"])).json()["coins"]
    r = (await client.post(url("easy", "accuse") + "?back=2", headers=t["headers"], json={"who": a["thief"], "lie": a["lie"], "con": con, "wit": wits[0] if wits else []})).json()
    assert r["ok"] and r["run"]["stars"] == 3 and r["run"]["paid"] == 0 and r["coins"] == before
    j = (await client.get("/v1/kikoja/archive", headers=t["headers"])).json()
    assert j["solved"] == 1 and [x for x in j["days"][1]["levels"] if x["level"] == "easy"][0]["solved"] is True


async def test_an_old_paid_puzzle_opens_with_the_same_coins_once(client):
    await configure(client)
    t = await make_tester(client, "kk-arc-4", coins=100)
    u = url("hard", "unlock") + "?back=3"
    assert (await client.get(url("hard") + "?back=3", headers=t["headers"])).json().get("puzzle") is None
    a = (await client.post(u, headers=t["headers"])).json()
    b = (await client.post(u, headers=t["headers"])).json()
    assert a["open"] and a["coins"] == 50 and b["coins"] == 50 and b["puzzle"]["S"]


# ---- the owner's start day (28 Nov 2026): «شروع از همین الان» makes today puzzle #1 -----------------------------------------------------
def test_the_puzzle_of_a_calendar_day_is_fixed_for_ever():
    """Day n is pool[n-1] whatever else changes: appending puzzles, a restart or a deploy never moves a day (28-29 Nov 2026)."""
    for lv in kikoja.LEVELS:
        pl = kikoja.level_pool(lv)
        first = kikoja.FIRST_DAY
        assert kikoja.puzzle_on(lv, first)["id"] == pl[0]["id"] and kikoja.puzzle_on(lv, first - timedelta(days=1)) is None
        for n in range(len(pl)):
            assert kikoja.puzzle_on(lv, first + timedelta(days=n))["id"] == pl[n]["id"]
        assert kikoja.puzzle_on(lv, first + timedelta(days=len(pl))) is None      # no repeat: the day simply has no puzzle yet
        assert kikoja.today_puzzle(lv)["id"] == pl[(TEST_DAY - first).days]["id"]


def test_adding_puzzles_does_not_move_any_day(monkeypatch):
    before = {lv: [kikoja.puzzle_on(lv, kikoja.FIRST_DAY + timedelta(days=n))["id"] for n in range(len(kikoja.level_pool(lv)))]
              for lv in kikoja.LEVELS}
    real = kikoja.level_pool
    monkeypatch.setattr(kikoja, "level_pool", lambda lv: real(lv) + [{"id": f"{lv}-extra-{i}", "level": lv} for i in range(40)])
    for lv in kikoja.LEVELS:
        after = [kikoja.puzzle_on(lv, kikoja.FIRST_DAY + timedelta(days=n))["id"] for n in range(len(before[lv]))]
        assert after == before[lv], lv
        assert kikoja.today_puzzle(lv)["id"] == before[lv][(TEST_DAY - kikoja.FIRST_DAY).days]
        assert kikoja.puzzle_on(lv, kikoja.FIRST_DAY + timedelta(days=len(before[lv])))["id"] == f"{lv}-extra-0"


def test_a_start_day_moves_the_first_day_and_the_archive_grows_from_there():
    today = kikoja.day()
    for lv in kikoja.LEVELS:
        pl = kikoja.level_pool(lv)
        fresh = {"start": today.isoformat()}
        assert kikoja.puzzle(lv, 0, fresh)["id"] == pl[0]["id"] and kikoja.puzzle(lv, 1, fresh) is None   # nothing before the start
        later = {"start": (today - timedelta(days=3)).isoformat()}
        assert kikoja.puzzle(lv, 0, later)["id"] == pl[3]["id"] and kikoja.puzzle(lv, 3, later)["id"] == pl[0]["id"]
        assert kikoja.puzzle(lv, 4, later) is None
        far = {"start": (today - timedelta(days=len(pl) + 2)).isoformat()}                                   # past the last puzzle: none
        assert kikoja.puzzle(lv, 0, far) is None
        assert kikoja.puzzle(lv, 0, {"start": (today + timedelta(days=2)).isoformat()}) is None             # a start in the future: not open yet
    assert kikoja.archive_days({"start": today.isoformat()}) == 0 and kikoja.day_number({"start": today.isoformat()}) == 1
    assert kikoja.archive_days({"start": (today - timedelta(days=30)).isoformat()}) == kikoja.ARCHIVE_DAYS
    assert kikoja.archive_days({}) == kikoja.ARCHIVE_DAYS and kikoja.day_number({}) == (TEST_DAY - kikoja.FIRST_DAY).days + 1
    pool_len = min(len(kikoja.level_pool(lv)) for lv in kikoja.LEVELS)
    assert kikoja.days_left({}) == pool_len - kikoja.day_number({}) >= 0


def test_a_broken_start_in_the_config_is_ignored():
    for bad in ("tomorrow", 5, "2026-13-45", ["x"]):
        assert kikoja.config({"kikoja": {"audience": "all", "start": bad}})["start"] is None


async def test_admin_start_restarts_the_game_and_keeps_the_start_when_the_audience_changes(client):
    await configure(client)
    t = await make_tester(client, "kk-start-1")
    _, ok = good_accusation()
    await client.post(url("easy", "accuse"), headers=t["headers"], json=ok)
    assert (await client.get("/admin/api/kikoja", headers=ADMIN)).json()["stats"]["runs"] >= 1
    r = await client.post("/admin/api/kikoja/start", headers=ADMIN)
    assert r.status_code == 200, r.text
    j = r.json()
    assert j["config"]["start"] == kikoja.day().isoformat() and j["config"]["audience"] == "testers" and j["day_number"] == 1
    assert j["stats"]["runs"] == 0 and j["today"] == kikoja.level_pool("easy")[0]["id"]
    arc = (await client.get("/v1/kikoja/archive", headers=t["headers"])).json()
    assert arc["visible"] and arc["days"] == [] and arc["total"] == 0
    assert (await client.get("/v1/kikoja/easy?back=1", headers=t["headers"])).status_code == 404
    r = await client.post("/admin/api/kikoja", headers=ADMIN, json={"audience": "off"})
    assert r.json()["config"]["audience"] == "off" and r.json()["config"]["start"] == kikoja.day().isoformat()


async def test_admin_start_is_refused_while_the_game_is_public(client):
    await configure(client, "all")
    assert (await client.post("/admin/api/kikoja/start", headers=ADMIN)).status_code == 409


async def test_a_day_without_a_puzzle_hides_the_game_and_the_panel_says_so(client, monkeypatch):
    await configure(client)
    t = await make_tester(client, "kk-end-1")
    monkeypatch.setattr(kikoja, "day", lambda dt=None: kikoja.FIRST_DAY + timedelta(days=len(kikoja.level_pool("easy"))))
    j = (await client.get("/v1/kikoja", headers=t["headers"])).json()
    assert not j.get("visible") or not j.get("levels")
    a = (await client.get("/admin/api/kikoja", headers=ADMIN)).json()
    assert a["days_left"] < 0 and a["day_number"] == len(kikoja.level_pool("easy")) + 1
    monkeypatch.setattr(kikoja, "day", lambda dt=None: TEST_DAY)
    assert (await client.get("/admin/api/kikoja", headers=ADMIN)).json()["days_left"] >= 0


async def test_every_step_is_logged_and_the_admin_report_and_log_show_it(client):
    """Amin, 29 Nov 2026: the log of «کی کجا؟» like the case log: the steps, in order, with the wrong step named; the report counts detectives."""
    from app import kikoja_log
    kikoja_log._seen.clear()
    await configure(client)
    t = await make_tester(client, "kk-log-1")
    other = await make_tester(client, "kk-log-2")
    assert (await client.get("/v1/kikoja", headers=t["headers"])).status_code == 200
    await client.get("/v1/kikoja", headers=t["headers"])                    # a refresh is not a second «card seen» (throttled)
    await client.get(url("easy"), headers=t["headers"])
    assert (await client.post(url("easy", "hint"), headers=t["headers"], json={"kind": "time"})).status_code == 200
    pz, ok = good_accusation()
    await client.post(url("easy", "accuse"), headers=t["headers"], json=ok | {"who": wrong_who(pz)})
    assert (await client.post(url("easy", "accuse"), headers=t["headers"], json=ok)).json()["ok"] is True
    await client.get(url("easy"), headers=other["headers"])
    for _ in range(3):
        await client.post(url("easy", "accuse"), headers=other["headers"], json=ok | {"who": wrong_who(pz)})

    log = (await client.get("/admin/api/kikoja/log", headers=ADMIN)).json()["items"]
    mine = [i["name"] for i in reversed(log) if i["pid"] == t["player_id"]]
    assert mine == ["kj_card", "kj_view", "kj_hint", "kj_wrong", "kj_solve"], mine
    wrong = next(i for i in log if i["name"] == "kj_wrong" and i["pid"] == t["player_id"])
    assert "دزد" in wrong["text"] and wrong["puzzle"] == pz["id"] and wrong["level"] == "easy"
    assert [i["name"] for i in log if i["pid"] == other["player_id"]].count("kj_fail") == 1
    only = (await client.get("/admin/api/kikoja/log?name=kj_solve&level=easy", headers=ADMIN)).json()["items"]
    assert [i["pid"] for i in only] == [t["player_id"]]
    byplayer = (await client.get("/admin/api/kikoja/log?player=" + other["player_id"][:8], headers=ADMIN)).json()["items"]
    assert byplayer and {i["pid"] for i in byplayer} == {other["player_id"]}
    assert "solution" not in str(log) and "answer" not in str(log)           # the log never carries the answer

    r = (await client.get("/admin/api/kikoja/report?days=1", headers=ADMIN)).json()
    e = r["funnel"]["easy"]
    assert r["card_players"] == 1 and e["viewed"] == 2 and e["played"] == 2 and e["solved"] == 1 and e["failed"] == 1
    assert e["wrong"] == {"who": 4} and e["hints"] == {"time": 1} and e["stars"] == {"1": 1}   # 3 - one mistake - one hint
    assert e["played_to_solved"] == 50.0 and r["funnel"]["hard"]["viewed"] == 0
    assert r["coins"]["kikoja_hint"]["n"] >= 1      # the coin log is shared with the other tests of the run
    assert any(x["id"] == pz["id"] and x["players"] == 2 and x["solved"] == 1 for x in r["puzzles"])
    assert r["daily"] and r["daily"][-1]["new"] == 2
    # a tester can be left out of the numbers
    none = (await client.get("/admin/api/kikoja/report?days=1&testers=false", headers=ADMIN)).json()
    assert none["players"] == 0 and none["funnel"]["easy"]["solved"] == 0
    # the player's own page in the panel reads the step as a sentence, not as a raw event name
    page = (await client.get(f"/admin/api/players/{t['player_id']}", headers=ADMIN)).json()
    assert any("کی کجا؟" in x.get("text", "") for x in page.get("timeline", []))


async def test_a_broken_log_never_breaks_the_game(client, monkeypatch):
    from app import kikoja_log

    class Boom:
        def __init__(self, *a, **k):
            raise RuntimeError("log down")
    await configure(client)
    t = await make_tester(client, "kk-log-3")
    monkeypatch.setattr(kikoja_log, "Event", Boom)
    kikoja_log._seen.clear()
    assert (await client.get("/v1/kikoja", headers=t["headers"])).status_code == 200
    assert (await client.post(url("easy", "hint"), headers=t["headers"], json={"kind": "time"})).status_code == 200
    _, ok = good_accusation()
    assert (await client.post(url("easy", "accuse"), headers=t["headers"], json=ok)).json()["ok"] is True


def test_the_movement_rule_is_told_inside_the_story_and_the_answer_stays_hidden():
    """1 Dec 2026: «۱۵ دقیقه، یک در» is part of the story the page shows (no app change); the stored story and the answer are untouched."""
    for lv in kikoja.LEVELS:
        for p in kikoja.level_pool(lv):
            pub = kikoja.public(p)
            assert pub["story"].startswith(p["story"]) and kikoja.RULE_NOTE in pub["story"] and "answer" not in pub
            assert (kikoja.LOCK_NOTE in pub["story"]) == bool(p.get("locks"))
            assert kikoja.RULE_NOTE not in p["story"]
