"""«کی کجا؟» (app/kikoja.py, Amin 25 Nov 2026): hidden unless the config shows it, the answer never leaks before the puzzle is solved,
the proof needs the witness when the contradiction alone does not clear the other speaker, three mistakes fail the file, the
reward and the hint price are paid once, and every pooled puzzle really has one thief and only true statements besides his lie.
SQLite and PostgreSQL."""
import asyncio
import base64
import hashlib
import json
import math
import subprocess
from collections import Counter
from pathlib import Path

import pytest
from sqlalchemy import delete

from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

from app import content, db, kikoja, missions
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


def url(level, action="", back=0, pv=2):
    """A call as the current app makes it (?pv=2); pv=None is a build from before 110."""
    query = ([f"pv={pv}"] if pv else []) + ([f"back={back}"] if back else [])
    return f"/v1/kikoja/{level}" + (f"/{action}" if action else "") + (("?" + "&".join(query)) if query else "")


HOME, ARCHIVE = "/v1/kikoja?pv=2", "/v1/kikoja/archive?pv=2"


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
    doors = kikoja.houses()[pz["house"]]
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
    for pool, suffix, nights in ((kikoja.pool(), "n", 60), (kikoja.classic_pool(), "", 30)):     # 60 modern / 30 classic nights per level, in this order
        assert {lv: [p['id'] for p in pool if p['level'] == lv] for lv in kikoja.LEVELS} == {
            lv: [f"{lv[0]}{i:03d}" + (suffix if i > 6 else "") for i in range(1, nights + 1)] for lv in kikoja.LEVELS}
        assert len({p['title'] for p in pool}) == len(pool)
        assert len({p['id'] for p in pool}) == len(pool)
    for pz in [*kikoja.pool(), *kikoja.classic_pool()]:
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


# Day n of a level is pool[n-1] for ever. Puzzles 1-4 are the ones already played when 5-30 were redrawn (1 Dec 2026): byte for byte
# what shipped. The second set freezes the whole pool of 30 as it is now; later work only APPENDS (tools/kikoja/generate.js).
FROZEN_FIRST_4 = {
    "easy": "824f3995320b5fc593504d4f6c5c78c2e490a307d4740523a3b5cecd164cb999",
    "medium": "f4d4c1d9e2e9ed1ef590a8eb31f864bbebb59aefa89d09a2b2a745b7b6251f28",
    "hard": "9cf11166ebc18d9beef7f7d774859ff00221c52bcbfb406c677c183a026de80b"
}
FROZEN_30_CLASSIC = {
    "easy": "b8da6be2d212c680def19b0cda0b3e5b1d6f3386c01a0ad58ee2a965b21f91c8",
    "medium": "d27e1bdb59d82fc29da0bc34450e5bd1c01d45a820c87568dfd938787d98ea5c",
    "hard": "bc5ccd88f718e509728dc80122cffab4b187dea3e465a967af7e7cee2998e0c1"
}
# 2 Dec 2026: places and names became varied from night 7. Nights 1-6 of both pools are the same bytes.
FROZEN_FIRST_6 = {
    "easy": "c0116e83f0afd1beb1ca225a8fea08ffe3599dcaad8d9780858263fb9518dfd2",
    "medium": "f7ed0c06c61667d8ff0fade460a8bdd4f33b8155b37d30261f8f8166d4b5f3e2",
    "hard": "b1fc081e5f078f56f9c7a371934fb20aeac83177db3f422d1679d37b054cf0d4"
}
FROZEN_30 = {
    "easy": "2132b00af3b1afd834267847e59ff55c9c8c0f06b73feb241027ca909a4efe42",
    "medium": "e18de007535a081de9195643c1e583c270395f6070da40759bec1c850521b70c",
    "hard": "e447c3b1c45c7aaa5e6a5a8785b3e1aa7897be6249bb8fddf181cc7d9e9a2ee8"
}


def raw_puzzles(text):
    """Every puzzle of a pool file with its exact bytes: [(puzzle, raw text)]."""
    dec, i, out = json.JSONDecoder(), 1, []
    while text[i] != "]":
        obj, j = dec.raw_decode(text, i)
        out.append((obj, text[i:j]))
        i = j + 1 if text[j] == "," else j
    return out


def rows_of(path, level):
    return [x for o, x in raw_puzzles(path.read_text(encoding="utf-8")) if o["level"] == level]


def digest(level, n, path=None):
    return hashlib.sha256("".join(rows_of(path or kikoja.POOL, level)[:n]).encode()).hexdigest()


def main_pool_text(name="puzzles.json"):
    try:
        r = subprocess.run(["git", "show", f"origin/main:server/app/content/kikoja/{name}"], cwd=kikoja.POOL.parent,
                           capture_output=True, check=False)
    except OSError:
        return None
    return r.stdout.decode("utf-8") if r.returncode == 0 else None


def test_the_days_already_played_are_byte_for_byte_what_shipped():
    for lv in kikoja.LEVELS:
        assert [p["id"] for p in kikoja.level_pool(lv)[:6]] == [f"{lv[0]}{i:03d}" for i in range(1, 7)]
        assert digest(lv, 4) == FROZEN_FIRST_4[lv], lv
        assert rows_of(kikoja.POOL, lv)[:6] == rows_of(kikoja.CLASSIC, lv)[:6], lv
        assert digest(lv, 6) == FROZEN_FIRST_6[lv], lv
        assert not any("faces" in p for p in kikoja.level_pool(lv)[:4]), lv


def test_both_pools_are_frozen():
    for lv in kikoja.LEVELS:
        assert digest(lv, 30) == FROZEN_30[lv], lv
        assert digest(lv, 30, kikoja.CLASSIC) == FROZEN_30_CLASSIC[lv], lv


def test_compared_with_main_the_played_nights_are_identical_and_later_work_only_appends():
    """Skipped where origin/main is not fetched. A main from before 2 Dec 2026 (no «n» ids) only shares nights 1-6."""
    text = main_pool_text()
    if text is None:
        pytest.skip("origin/main is not fetched in this checkout")
    redrawn = not any(o["id"].endswith("n") for o, _ in raw_puzzles(text))
    for lv in kikoja.LEVELS:
        old = [x for o, x in raw_puzzles(text) if o["level"] == lv]
        keep = 6 if redrawn else len(old)
        assert rows_of(kikoja.POOL, lv)[:keep] == old[:keep], lv
    classic = text if redrawn else main_pool_text("puzzles_classic.json")
    assert [x for _, x in raw_puzzles(kikoja.CLASSIC.read_text(encoding="utf-8"))] == [x for _, x in raw_puzzles(classic)]


def test_no_night_is_repeated():
    for pool in (kikoja.pool(), kikoja.classic_pool()):
        nights = {(p["story"], tuple(c[0] for c in p["cast"])) for p in pool}
        assert len(nights) == len(pool)
        assert len({json.dumps(p["S"], sort_keys=True) for p in pool}) == len(pool)
        assert len({p["story"] for p in pool}) == len(pool)


def test_variety_inside_each_level():
    """«کی کجا؟: تنوع» (docs/operations.md): the 24 redrawn nights (7-30) of every level."""
    names = faces_config()["names"]
    classic_houses = {"qolhak", "kashan"}
    assert len(set(kikoja.houses()) - classic_houses) >= 6
    plans = {tuple(sorted((r["x"], r["y"], r["w"], r["h"]) for r in h["rooms"])) for h in kikoja.houses().values()}
    assert len(plans) >= 6
    for lv in kikoja.LEVELS:
        pl = kikoja.level_pool(lv)[:30]
        new = pl[6:]
        assert max(Counter(p["house"] for p in new).values()) <= 4, lv
        assert len({p["house"] for p in new} - classic_houses) >= 6, lv
        thieves = [p["cast"][p["answer"]["thief"]][1] for p in new]
        assert max(Counter(thieves).values()) <= 3, lv
        for i in range(6, 30):                     # also across the border between night 6 and night 7
            a, b = pl[i - 1], pl[i]
            assert a["house"] != b["house"], (lv, i + 1)
            assert not {c[0] for c in a["cast"]} & {c[0] for c in b["cast"]}, (lv, i + 1)
            assert a["cast"][a["answer"]["thief"]][1] != b["cast"][b["answer"]["thief"]][1], (lv, i + 1)
        cast = {c[0] for p in new for c in p["cast"]}
        assert len(cast) >= 24, lv
        for p in new:
            assert p["names"] == [names.get(c[0], p["names"][i]) for i, c in enumerate(p["cast"])] and len(set(p["names"])) == p["n"], p["id"]
            assert p["place"] == kikoja.houses()[p["house"]]["name"] and p["night"] and p["obj"], p["id"]
        assert len({p["obj"] for p in new}) >= 8 and len({p["night"] for p in new}) >= 8, lv
        lies = [next(s for s in p["S"] if s["id"] == p["answer"]["lie"])["kind"] for p in new]
        assert len(set(lies)) >= 4, (lv, Counter(lies))


def test_variety_over_all_sixty_nights_and_the_new_places_and_names():
    """Amin, 5 Dec 2026: 30 more nights per level (31-60) in new places and with new names."""
    names = faces_config()["names"]
    before = {"qolhak", "kashan", "lahijan", "tabriz", "shiraz", "isfahan", "yusefabad", "kerman"}
    newcomers = {"elham", "parisa", "sepideh", "omid", "sina", "milad", "hamid", "majid", "saeed", "asghar", "jalal", "habib",
                 "azadeh", "shirin", "nahid", "mehri", "ashraf", "robabeh"}
    assert len(kikoja.houses()) >= 18
    for lv in kikoja.LEVELS:
        pl = kikoja.level_pool(lv)
        assert len(pl) == 60 and all(int(p.get("pv", 2)) == 3 for p in pl[30:]) and all("pv" not in p for p in pl[:30])
        fresh, last = pl[6:], pl[30:]
        assert max(Counter(p["house"] for p in fresh).values()) <= 4, lv
        assert len({p["house"] for p in last} - before) >= 8, lv
        assert max(Counter(p["house"] for p in last).values()) <= 4, lv
        assert len({c[0] for p in last for c in p["cast"]} & newcomers) >= 12, lv
        for i in range(6, 60):
            a, b = pl[i - 1], pl[i]
            assert a["house"] != b["house"], (lv, i + 1)
            assert not {c[0] for c in a["cast"]} & {c[0] for c in b["cast"]}, (lv, i + 1)
            assert a["cast"][a["answer"]["thief"]][1] != b["cast"][b["answer"]["thief"]][1], (lv, i + 1)
        assert len({p["title"] for p in pl}) == 60 and len({p["id"] for p in pl}) == 60, lv
        for p in last:
            assert p["names"] == [names.get(c[0], p["names"][i]) for i, c in enumerate(p["cast"])] and len(set(p["names"])) == p["n"], p["id"]
            assert p["place"] == kikoja.houses()[p["house"]]["name"] and p["night"] and p["obj"], p["id"]
        lies = [next(s for s in p["S"] if s["id"] == p["answer"]["lie"])["kind"] for p in last]
        assert len(set(lies)) >= 4, (lv, Counter(lies))
    for n in ("elham", "omid", "hamid", "asghar", "azadeh", "mehri"):
        assert n in names and sum(1 for g in faces_config()["groups"] if n in g["people"]) == 1, n


def test_every_house_is_a_valid_plan():
    for key, h in kikoja.houses().items():
        ids = [r["id"] for r in h["rooms"]]
        assert len(ids) == len(set(ids)) >= 6, key
        cells = {}
        for r in h["rooms"]:
            for dx in range(r["w"]):
                for dy in range(r["h"]):
                    c = (r["x"] + dx, r["y"] + dy)
                    assert c not in cells, (key, c)
                    cells[c] = r["id"]
        adj = {i: set() for i in ids}
        for a, b in h["doors"]:
            assert any(cells.get((x + dx, y + dy)) == b for (x, y), v in cells.items() if v == a for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))), (key, a, b)
            adj[a].add(b)
            adj[b].add(a)
        seen, todo = {ids[0]}, [ids[0]]
        while todo:
            for y in adj[todo.pop()] - seen:
                seen.add(y)
                todo.append(y)
        assert seen == set(ids), key


def test_a_page_two_build_never_gets_a_night_it_cannot_draw():
    for lv in kikoja.LEVELS:
        for n in (0, 29, 30, 59):
            d = kikoja.FIRST_DAY + timedelta(days=n)
            two, three = kikoja.puzzle_on(lv, d, pv=2), kikoja.puzzle_on(lv, d, pv=3)
            assert three is not None and three["id"] == kikoja.level_pool(lv)[n]["id"]
            assert (two is None) == (n >= 30)
            assert kikoja.puzzle_on(lv, d, modern=False) is None or n < 30
    old = kikoja.FIRST_DAY + timedelta(days=30)
    for build, ok in ((116, False), (117, True)):
        player = type("P", (), {"app_version": build})()
        assert kikoja.mission_open({"audience": "all"}, player, old.isoformat()) is ok, build


async def test_the_server_hides_night_31_from_old_pages_and_shows_it_to_the_new_one(client, monkeypatch):
    await configure(client)
    t = await make_tester(client, "kk-pv-31")
    monkeypatch.setattr(kikoja, "day", lambda dt=None: kikoja.FIRST_DAY + timedelta(days=30))
    old = (await client.get("/v1/kikoja?pv=2", headers=t["headers"])).json()
    assert not old.get("visible") or not old.get("levels")
    new = (await client.get("/v1/kikoja?pv=3", headers=t["headers"])).json()
    assert new["visible"] and [x["id"] for x in new["levels"]] == [kikoja.level_pool(lv)[30]["id"] for lv in kikoja.LEVELS]
    assert (await client.get(url("easy", pv=2), headers=t["headers"])).status_code == 404
    assert (await client.get(url("easy", pv=3), headers=t["headers"])).status_code == 200


# ---- portraits per puzzle (tools/kikoja/faces.json) -------------------------------------------------------------------------
REPO = Path(__file__).resolve().parents[2]


def faces_config():
    return json.loads((REPO / "server" / "tools" / "kikoja" / "faces.json").read_text(encoding="utf-8"))


def fnv(text):
    h = 2166136261
    for ch in text:
        h = ((h ^ ord(ch)) * 16777619) & 0xFFFFFFFF
    return h


def test_faces_are_stored_deterministic_and_never_twice_in_one_puzzle():
    cfg = faces_config()
    for lv in kikoja.LEVELS:
        for i, p in [*enumerate(kikoja.level_pool(lv)), *enumerate(kikoja.level_pool(lv, False))]:
            if i < 4:
                assert "faces" not in p
                continue
            used = []
            for person, _role in p["cast"]:
                group = next(g for g in cfg["groups"] if person in g["people"])
                free = [f for f in group["pool"] if f not in used]
                used.append(free[fnv(f"{p['id']}:{person}") % len(free)])
            assert p["faces"] == used and len(set(used)) == len(used) == p["n"], p["id"]
    shown = {f for p in kikoja.pool() for f in p.get("faces", [])}
    assert len(shown) >= 24, "the pools are really used"
    assert all("faces" in kikoja.public(p) for p in kikoja.level_pool("easy")[4:])   # the phone gets the choice


def test_portraits_match_gender_and_age_and_women_keep_the_head_covering():
    cfg = faces_config()
    reg = {a["id"]: a for a in json.loads((REPO / "docs" / "art-registry.json").read_text(encoding="utf-8"))["portraits"]}
    extra = set()
    for g in cfg["groups"]:
        assert all(cfg["default"][person] in g["pool"] for person in g["people"])
        assert len(g["pool"]) >= 5                                # more than the largest group of one puzzle needs
        for face in g["pool"]:
            a = reg[face]
            assert a["apparent_gender"] == g["gender"], face
            assert g["ages"][0] <= a["apparent_age"] <= g["ages"][1], face
            assert not a["uniform"], face
            if g["gender"] == "f":
                assert a["head_covering"] in ("scarf", "scarf_hair_visible"), face
            assert (REPO / "app" / "assets" / "portraits" / f"{face}.webp").stat().st_size <= 18000, face
            if face not in cfg["default"].values():
                extra.add(face)
    shipped_before = {f for p in kikoja.classic_pool() for f in p.get("faces", [])} | set(cfg["default"].values())
    assert len(extra - shipped_before) <= 24                      # the new places and names brought at most 24 more portraits


def test_the_page_carries_exactly_those_portraits_and_stays_small():
    cfg = faces_config()
    page = (REPO / "app" / "assets" / "kikoja" / "index.html").read_text(encoding="utf-8")
    wanted = {f for g in cfg["groups"] for f in g["pool"]}
    block = page[page.index("const IMG = {"):page.index("const FACE = ")]
    for face in wanted:
        data = base64.b64encode((REPO / "app" / "assets" / "portraits" / f"{face}.webp").read_bytes()).decode()
        assert f'{face}:"data:image/webp;base64,{data}"' in block, face
    assert block.count("data:image/webp") == len(wanted)
    assert all(f in wanted for p in kikoja.pool() for f in p.get("faces", []))
    assert len(page.encode()) <= 1_000_000


def test_quality_of_the_later_nights():
    """From night 5 on the thief never just denies having been near the room; medium and hard always need a witness."""
    for lv in kikoja.LEVELS:
        for p in kikoja.level_pool(lv)[4:]:
            lie = next(s for s in p["S"] if s["id"] == p["answer"]["lie"])
            assert not (lie["kind"] == "never" and lie["r"] == p["target"]), p["id"]
            if lv != "easy":
                assert all(w for w in p["answer"]["cons"].values()), p["id"]
        for p in kikoja.level_pool(lv):
            a = p["answer"]
            assert a["thief"] in a["hints"]["pair"] and len(set(a["hints"]["pair"])) == 2, p["id"]
            assert 0 <= a["hints"]["time"] < p["T"], p["id"]


def test_the_classic_pool_ends_on_day_thirty_and_the_modern_one_on_day_sixty():
    for lv in kikoja.LEVELS:
        assert kikoja.puzzle_on(lv, date(2026, 12, 28))["id"] == f"{lv[0]}030n"
        assert kikoja.puzzle_on(lv, date(2026, 12, 28), modern=False)["id"] == f"{lv[0]}030"
        assert kikoja.puzzle_on(lv, date(2026, 12, 29), modern=False) is None
        assert kikoja.puzzle_on(lv, date(2026, 12, 29), pv=2) is None and kikoja.puzzle_on(lv, date(2026, 12, 29))["id"] == f"{lv[0]}031n"
        assert kikoja.puzzle_on(lv, date(2027, 1, 27))["id"] == f"{lv[0]}060n"
        assert kikoja.puzzle_on(lv, date(2027, 1, 28)) is None


def test_every_accepted_proof_is_sound_and_leaks_nothing_wrong():
    for pz in [*kikoja.pool(), *kikoja.classic_pool()]:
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
    shape = {"easy": (4, 4), "medium": (5, 5), "hard": (6, 5)}
    for lv, (n, T) in shape.items():     # old builds can only draw the first two houses; the new pool uses every place
        assert all(p["house"] in ("qolhak", "kashan") and (p["n"], p["T"]) == (n, T) for p in kikoja.level_pool(lv, False)), lv
        assert all(p["house"] in kikoja.houses() and (p["n"], p["T"]) == (n, T) for p in kikoja.level_pool(lv)), lv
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
    assert (await client.get(HOME, headers=t["headers"])).json() == {"visible": False}   # off, even for testers
    await configure(client)
    assert (await client.get(HOME, headers=plain["headers"])).json() == {"visible": False}
    for path in ("hint", "accuse", "reopen", "unlock"):
        r = await client.post(url("easy", path), headers=plain["headers"], json={"kind": "time", "who": 0, "lie": "s0", "con": "s1"})
        assert r.status_code == 404, path
    assert (await client.get(url("easy"), headers=plain["headers"])).status_code == 404
    assert (await client.get("/v1/kikoja/impossible", headers=t["headers"])).status_code == 422


async def test_a_tester_sees_three_tiles_and_the_free_puzzle_without_the_answer(client):
    await configure(client)
    t = await make_tester(client, "kk-view-1")
    j = (await client.get(HOME, headers=t["headers"])).json()
    assert j["visible"] and [x["level"] for x in j["levels"]] == ["easy", "medium", "hard"] and j["next_at"]
    assert [(x["price"], x["open"]) for x in j["levels"]] == [(0, True), (30, False), (50, False)]
    assert "puzzle" not in str(j) and "answer" not in str(j) and "paths" not in str(j)
    e = (await client.get(url("easy"), headers=t["headers"])).json()
    assert e["puzzle"]["S"] and "answer" not in e["puzzle"] and "reveal" not in e and "paths" not in str(e)
    assert e["run"] == {"mistakes": 0, "hints": [], "reopened": False, "solved": False, "failed": False, "stars": 0, "secs": 0, "paid": 0}
    await configure(client, "all")
    plain = await new_player(client, "kk-all-1", aged=True)
    assert (await client.get(HOME, headers=plain["headers"])).json()["visible"] is True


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
    tiles = (await client.get(HOME, headers=t["headers"])).json()["levels"]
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
    tiles = (await client.get(HOME, headers=t["headers"])).json()["levels"]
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
    monkeypatch.setattr(kikoja, "today_puzzle", lambda level="easy", back=0, modern=True, pv=3: pz)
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
    assert st["by_level"]["hard"]["puzzles"] == 60 and st["by_level"]["hard"]["today"].startswith("h")


# ---- the archive (Amin, 25 Nov 2026): the last 7 days, same rules, no coins back for the free level -----------------------------------
def test_the_archive_never_reaches_today_and_its_days_are_all_different():
    for lv in kikoja.LEVELS:
        ids = [kikoja.today_puzzle(lv, b)["id"] for b in range(0, kikoja.ARCHIVE_DAYS + 1)]
        assert len(set(ids)) == kikoja.ARCHIVE_DAYS + 1, (lv, ids)   # room for more days later: the pool must stay bigger than the archive


async def test_archive_lists_seven_days_of_three_tiles_without_statements(client):
    await configure(client)
    t = await make_tester(client, "kk-arc-1")
    j = (await client.get(ARCHIVE, headers=t["headers"])).json()
    assert j["visible"] and j["total"] == 21 and j["solved"] == 0 and [d["back"] for d in j["days"]] == list(range(1, 8))
    assert all([x["level"] for x in d["levels"]] == ["easy", "medium", "hard"] for d in j["days"])
    assert [(x["price"], x["open"]) for x in j["days"][0]["levels"]] == [(0, True), (30, False), (50, False)]
    assert "puzzle" not in str(j) and "answer" not in str(j) and "paths" not in str(j)
    plain = await new_player(client, "kk-arc-2", aged=True)
    assert (await client.get(ARCHIVE, headers=plain["headers"])).json() == {"visible": False}
    assert (await client.get(url("easy", back=8), headers=t["headers"])).status_code == 422


async def test_an_old_free_puzzle_is_played_for_plaques_and_pays_no_coins(client):
    await configure(client)
    t = await make_tester(client, "kk-arc-3")
    pz = kikoja.today_puzzle("easy", 2)
    e = (await client.get(url("easy", back=2), headers=t["headers"])).json()
    assert e["id"] == pz["id"] and pz["id"] != kikoja.today_puzzle("easy")["id"]
    a = pz["answer"]
    con, wits = next(iter(a["cons"].items()))
    before = (await client.get(HOME, headers=t["headers"])).json()["coins"]
    r = (await client.post(url("easy", "accuse", back=2), headers=t["headers"], json={"who": a["thief"], "lie": a["lie"], "con": con, "wit": wits[0] if wits else []})).json()
    assert r["ok"] and r["run"]["stars"] == 3 and r["run"]["paid"] == 0 and r["coins"] == before
    j = (await client.get(ARCHIVE, headers=t["headers"])).json()
    assert j["solved"] == 1 and [x for x in j["days"][1]["levels"] if x["level"] == "easy"][0]["solved"] is True


async def test_an_old_paid_puzzle_opens_with_the_same_coins_once(client):
    await configure(client)
    t = await make_tester(client, "kk-arc-4", coins=100)
    u = url("hard", "unlock", back=3)
    assert (await client.get(url("hard", back=3), headers=t["headers"])).json().get("puzzle") is None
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
    monkeypatch.setattr(kikoja, "level_pool", lambda lv, modern=True: real(lv, modern) + [{"id": f"{lv}-extra-{i}", "level": lv} for i in range(40)])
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
    arc = (await client.get(ARCHIVE, headers=t["headers"])).json()
    assert arc["visible"] and arc["days"] == [] and arc["total"] == 0
    assert (await client.get(url("easy", back=1), headers=t["headers"])).status_code == 404
    r = await client.post("/admin/api/kikoja", headers=ADMIN, json={"audience": "off"})
    assert r.json()["config"]["audience"] == "off" and r.json()["config"]["start"] == kikoja.day().isoformat()


async def test_admin_start_is_refused_while_the_game_is_public(client):
    await configure(client, "all")
    assert (await client.post("/admin/api/kikoja/start", headers=ADMIN)).status_code == 409


async def test_a_day_without_a_puzzle_hides_the_game_and_the_panel_says_so(client, monkeypatch):
    await configure(client)
    t = await make_tester(client, "kk-end-1")
    monkeypatch.setattr(kikoja, "day", lambda dt=None: kikoja.FIRST_DAY + timedelta(days=len(kikoja.level_pool("easy"))))
    j = (await client.get(HOME, headers=t["headers"])).json()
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
    assert (await client.get(HOME, headers=t["headers"])).status_code == 200
    await client.get(HOME, headers=t["headers"])                    # a refresh is not a second «card seen» (throttled)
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
    assert (await client.get(HOME, headers=t["headers"])).status_code == 200
    assert (await client.post(url("easy", "hint"), headers=t["headers"], json={"kind": "time"})).status_code == 200
    _, ok = good_accusation()
    assert (await client.post(url("easy", "accuse"), headers=t["headers"], json=ok)).json()["ok"] is True


def test_old_builds_read_the_movement_rule_in_the_story_and_new_ones_get_it_as_a_field():
    for lv in kikoja.LEVELS:
        for p in kikoja.level_pool(lv, False):
            old = kikoja.public(p, False)
            assert old["story"].startswith(p["story"]) and kikoja.RULE_NOTE in old["story"] and "answer" not in old and "rules" not in old
            assert (kikoja.LOCK_NOTE in old["story"]) == bool(p.get("locks"))
        for p in kikoja.level_pool(lv):
            new = kikoja.public(p)
            assert new["story"] == p["story"] and kikoja.RULE_NOTE not in new["story"] and "answer" not in new
            assert new["rules"] == {"step_minutes": 15, "doors_per_step": 1, "locked_closed": True, "liars": 1}
            assert new["place"] and new["night"] and new["short"].startswith(p["obj"]) and "توی  " not in new["short"]


async def test_each_build_gets_the_pool_it_can_draw(client):
    await configure(client)
    t = await make_tester(client, "kk-pv-1")
    old = (await client.get(url("easy", pv=None), headers=t["headers"])).json()
    new = (await client.get(url("easy"), headers=t["headers"])).json()
    assert old["id"] == "e012" and old["house"] in ("qolhak", "kashan") and "rules" not in old["puzzle"]
    assert kikoja.RULE_NOTE in old["puzzle"]["story"]
    assert new["id"] == "e012n" and new["puzzle"]["rules"] and kikoja.RULE_NOTE not in new["puzzle"]["story"]
    assert new["place"] == new["puzzle"]["place"] and len(new["grid"]) >= 6
    assert (await client.get("/v1/kikoja?pv=0", headers=t["headers"])).status_code == 422


async def test_a_file_started_on_an_old_build_stays_after_the_update(client):
    await configure(client)
    t = await make_tester(client, "kk-pv-2")
    pz = kikoja.today_puzzle("easy", 0, False)
    wrong = {"who": wrong_who(pz), "lie": "s0", "con": "s1"}
    assert (await client.post(url("easy", "accuse", pv=None), headers=t["headers"], json=wrong)).json()["run"]["mistakes"] == 1
    j = (await client.get(url("easy"), headers=t["headers"])).json()
    assert j["id"] == pz["id"] and j["run"]["mistakes"] == 1
    assert [x["id"] for x in (await client.get(HOME, headers=t["headers"])).json()["levels"]][0] == pz["id"]


async def test_two_builds_never_pay_the_reward_or_the_unlock_twice(client):
    await configure(client)
    t = await make_tester(client, "kk-pv-3")
    _, new = good_accusation()
    assert (await client.post(url("easy", "accuse"), headers=t["headers"], json=new)).json()["run"]["paid"] == kikoja.REWARD
    pz = kikoja.today_puzzle("easy", 0, False)
    a = pz["answer"]
    con, wits = next(iter(a["cons"].items()))
    old = {"who": a["thief"], "lie": a["lie"], "con": con, "wit": wits[0] if wits else []}
    j = (await client.post(url("easy", "accuse", pv=None), headers=t["headers"], json=old)).json()
    assert j["ok"] and j["run"]["paid"] == 0
    assert await balance(t["player_id"]) == 500 + kikoja.REWARD
    for pv in (2, None):
        assert (await client.post(url("hard", "unlock", pv=pv), headers=t["headers"])).json()["open"] is True
    assert await balance(t["player_id"]) == 500 + kikoja.REWARD - kikoja.UNLOCK["hard"]


async def test_the_guide_and_the_find_are_logged_once_and_earn_nothing(client):
    from app import kikoja_log
    kikoja_log._seen.clear()
    await configure(client)
    t = await make_tester(client, "kk-seen-1")
    for what in ("guide", "find"):
        for _ in range(3):
            assert (await client.post(url("easy", "seen"), headers=t["headers"], json={"what": what})).json() == {"ok": True}
    assert (await client.post(url("hard", "seen"), headers=t["headers"], json={"what": "find"})).status_code == 200   # locked: nothing logged
    assert (await client.post(url("easy", "seen"), headers=t["headers"], json={"what": "solve"})).status_code == 422
    plain = await new_player(client, "kk-seen-2", aged=True)
    assert (await client.post(url("easy", "seen"), headers=plain["headers"], json={"what": "guide"})).status_code == 404
    log = (await client.get("/admin/api/kikoja/log", headers=ADMIN)).json()["items"]
    mine = sorted(i["name"] for i in log if i["pid"] == t["player_id"])
    assert mine == ["kj_find", "kj_guide"], mine
    funnel = (await client.get("/admin/api/kikoja/report?days=1", headers=ADMIN)).json()["funnel"]
    assert funnel["easy"]["guide"] == 1 and funnel["easy"]["found"] == 1 and funnel["hard"]["found"] == 0
    assert await balance(t["player_id"]) == 500


def test_the_page_finds_an_impossible_walk_only_from_what_was_pinned():
    script = """
const {kkImpossibleMove: f} = require(process.argv[1]);
const doors = [['a','b'],['b','c'],['c','d']];
const s = (id, ...c) => ({id, cons: c});
console.log(JSON.stringify([
  f([s('x', [0, 0, 'a', false]), s('y', [0, 1, 'c', false])], doors, []),
  f([s('x', [0, 0, 'a', false]), s('y', [0, 2, 'c', false])], doors, []),
  f([s('x', [0, 0, 'a', false]), s('y', [0, 1, 'b', false])], doors, [['a', 'b', 0]]),
  f([s('x', [0, 0, 'a', false]), s('y', [1, 1, 'd', false])], doors, []),
  f([s('x', [0, 0, 'a', false]), s('y', [0, 1, 'd', true])], doors, []),
  f([s('x', [0, 0, 'a', false])], doors, []),
]));
"""
    r = subprocess.run(["node", "-e", script, str(REPO / "tools" / "kikoja_page" / "move.js")], capture_output=True, text=True, check=True)
    far, ok, locked, other, negative, alone = json.loads(r.stdout)
    assert far == {"a": "x", "b": "y", "q": 0, "from": "a", "t1": 0, "to": "c", "t2": 1}
    assert locked["to"] == "b"
    assert ok is None and other is None and negative is None and alone is None


# ---- the daily mission (app/missions.py, 1 Dec 2026) ------------------------------------------------------------------------
KK_TITLE = "یه معمای «کی کجا؟» حل کن"


def mission_clock(monkeypatch, day_iso):
    """Noon of a calendar day: the mission day of that moment is `day_iso`."""
    y, m, d = (int(x) for x in day_iso.split("-"))
    monkeypatch.setattr(content, "now_local", lambda: datetime(y, m, d, 12, 0, tzinfo=ZoneInfo("Asia/Tehran")))
    assert content.mission_day_str() == day_iso


async def mission_ids(client, p):
    return [m["id"] for m in (await client.get("/v1/missions", headers=p["headers"])).json()["missions"]]


def test_the_kikoja_mission_takes_the_third_place_every_other_day_and_never_a_weekend():
    seen = 0
    for n in range(28):
        d = (missions.KIKOJA_FROM + timedelta(days=n)).isoformat()
        base, mine = missions.for_day(d), missions.for_day(d, kikoja=True)
        assert len(mine) == 3 and mine[:2] == base[:2]
        if base[2].group != "weekend" and n % 2 == 0:
            assert mine[2].id == "kikoja_solve" and mine[2].title == KK_TITLE
            seen += 1
        else:
            assert mine == base
        assert "kikoja_solve" not in [m.id for m in base]
    assert seen >= 8
    before = (missions.KIKOJA_FROM - timedelta(days=2)).isoformat()
    assert missions.for_day(before, kikoja=True) == missions.for_day(before)


async def test_the_mission_shows_only_when_the_game_is_visible(client, monkeypatch):
    mission_clock(monkeypatch, "2026-12-09")        # a Wednesday, an even step from KIKOJA_FROM
    plain = await new_player(client, "kk-mis-plain", aged=True)
    t = await make_tester(client, "kk-mis-tester")
    assert "kikoja_solve" not in await mission_ids(client, t)           # audience off
    await configure(client)
    assert "kikoja_solve" in await mission_ids(client, t)
    assert "kikoja_solve" not in await mission_ids(client, plain)
    await configure(client, "all")
    assert "kikoja_solve" in await mission_ids(client, plain)
    await configure(client, "off")
    assert "kikoja_solve" not in await mission_ids(client, plain)


async def test_a_solve_finishes_the_mission_once_and_pays_nothing_extra(client, monkeypatch):
    mission_clock(monkeypatch, "2026-12-09")
    await configure(client)
    t = await make_tester(client, "kk-mis-solve")
    pz, ok = good_accusation()
    wrong = (await client.post(url("easy", "accuse"), headers=t["headers"], json=ok | {"who": wrong_who(pz)})).json()
    assert "gains" not in wrong
    row = (await client.get("/v1/missions", headers=t["headers"])).json()["missions"][2]
    assert row["id"] == "kikoja_solve" and not row["done"] and row["progress"] == 0
    a, b = await asyncio.gather(client.post(url("easy", "accuse"), headers=t["headers"], json=ok),
                                client.post(url("easy", "accuse"), headers=t["headers"], json=ok))
    assert sorted([a.status_code, b.status_code]) == [200, 409]
    won = (a if a.status_code == 200 else b).json()
    assert won["gains"]["missions_done"] == [KK_TITLE] and won["gains"]["xp"] == 0
    row = (await client.get("/v1/missions", headers=t["headers"])).json()["missions"][2]
    assert row["done"] and row["progress"] == 1
    assert await balance(t["player_id"]) == 500          # one mistake: no win reward, and the mission itself pays no coins
    # a second solve the same day does not finish it again
    await client.post(url("hard", "unlock"), headers=t["headers"])
    _, hard = good_accusation("hard")
    j = (await client.post(url("hard", "accuse"), headers=t["headers"], json=hard)).json()
    assert j["ok"] and j["gains"]["missions_done"] == []


def test_the_page_gets_an_id_whose_digits_it_can_read():
    # 7 Dec 2026: the page computes `+id.slice(1)`; an id like «e009n» gave NaN and «تو X بودم؛ undefined».
    for p in kikoja.pool():
        q = kikoja.public(p, True)
        assert q["id"][1:].isdigit() and q["id"][0] == p["id"][0], p["id"]
    assert kikoja.public(kikoja.classic_pool()[10], False)["id"][1:].isdigit()
