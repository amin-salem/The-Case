"""«دفتر کارآگاه», the season pass (board 6, 2 Dec 2026): ten levels of 100 points. A solved case gives 40, a finished
daily mission 20, a solved «کی کجا؟» 20. The free column is everybody's; the paid column needs the season pass
(product season_pass, app/shop.py) or a running VIP card. A level can also be bought with 60 coins.

Points change only by an atomic upsert; a reward is a row of shop_claims, claimed once under the player lock."""
from __future__ import annotations

import logging

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from sqlalchemy.ext.asyncio import AsyncSession

from . import avatars, content, economy as eco, shop, tools, vip
from .config import get_settings
from .models import CaseProgress, Player, SeasonProgress, utcnow
from .util import add_coins

log = logging.getLogger("season")

NAME = "شهر بی‌خواب"
LEVELS = 10
STEP = 100
POINTS = {"case": 40, "mission": 20, "kikoja": 20}
LEVEL_COST = 60


def _tool(kind, n=1, value=0):
    return {"kind": "tools", "tool": kind, "n": n, "value": value}


def _coins(n):
    return {"kind": "coins", "n": n, "value": 0}


def _look(item, value):
    return {"kind": "look", "id": item, "value": value}


FREE = [_tool("magnifier"), _coins(10), _tool("magnifier"), _coins(10), _tool("fingerprint"),
        _tool("magnifier"), _coins(10), _tool("magnifier"), _tool("fingerprint"), _coins(20)]
PAID = [_tool("fingerprint", 2, 130), _look("frame_scroll", 400), _tool("camera", 1, 100), {"kind": "case", "value": 150},
        _look("frame_chain", 700), _tool("camera", 2, 200), _look("ex_alchemist", 600), {"kind": "case", "value": 150},
        {"kind": "retry", "value": 150}, _look(shop.SEASON["frame"], 1600)]   # the month's own frame (4 Dec 2026)
TRACKS = {"free": FREE, "paid": PAID}


class Refused(Exception):
    def __init__(self, status: int, code: str):
        super().__init__(code)
        self.status, self.code = status, code


async def points(session: AsyncSession, player_id: str) -> int:
    return int(await session.scalar(select(SeasonProgress.points).where(
        SeasonProgress.player_id == player_id, SeasonProgress.season == shop.SEASON["id"])) or 0)


async def add(session: AsyncSession, player_id: str, n: int) -> None:
    """Adds points to the running season (nothing after its last day or with the kill switch). Caller commits."""
    if n <= 0 or not get_settings().season_pass_enabled or not shop.season_open():
        return
    insert = pg_insert if session.get_bind().dialect.name == "postgresql" else sqlite_insert
    stmt = insert(SeasonProgress).values(player_id=player_id, season=shop.SEASON["id"], points=n, updated_at=utcnow())
    await session.execute(stmt.on_conflict_do_update(index_elements=["player_id", "season"],
                                                     set_={"points": SeasonProgress.points + n, "updated_at": utcnow()}))


def level_of(pts: int) -> int:
    return min(LEVELS, pts // STEP)


async def state(session: AsyncSession, player: Player) -> dict:
    pts = await points(session, player.id)
    mine = await shop.claimed(session, player.id)
    sid = shop.SEASON["id"]
    done = level_of(pts)
    return {"enabled": get_settings().season_pass_enabled, "id": sid, "title": shop.SEASON["title"], "name": NAME,
            "days_left": shop.days_left(), "open": shop.season_open(), "points": pts, "level": done,
            "in_level": STEP if done >= LEVELS else pts % STEP, "step": STEP, "premium": f"season_pass:{sid}" in mine or vip.active(player),
            "level_cost": LEVEL_COST, "frame": shop.SEASON["frame"], "paid_value": sum(r["value"] for r in PAID), "earn": dict(POINTS),
            "levels": [{"n": i + 1, "free": FREE[i], "paid": PAID[i], "free_claimed": f"pass:{sid}:free:{i + 1}" in mine,
                        "paid_claimed": f"pass:{sid}:paid:{i + 1}" in mine} for i in range(LEVELS)]}


async def buy_level(session: AsyncSession, player: Player, level: int) -> None:
    """Buys level `level` (the next one) for coins. Asking again for a level already reached costs nothing."""
    done = level_of(await points(session, player.id))
    if level <= done:
        return
    if not get_settings().season_pass_enabled or not shop.season_open():
        raise Refused(409, "season_over")
    if level != done + 1:
        raise Refused(409, "not_next_level")
    await add_coins(session, player, -LEVEL_COST, f"pass_level:{level}")
    await add(session, player.id, STEP)


async def _case_of(session: AsyncSession, player: Player, case_id: str | None) -> tuple:
    today = content.todays_case()
    c = next((x for x in content.opened() if x.id == case_id and (today is None or x.id != today.id)), None)
    if c is None:
        raise Refused(422, "choose_case")
    p = await session.scalar(select(CaseProgress).where(CaseProgress.player_id == player.id, CaseProgress.case_id == c.id)
                             .execution_options(populate_existing=True))
    return c, p


async def claim(session: AsyncSession, player: Player, level: int, track: str, case_id: str | None) -> None:
    """Gives one reward once. The caller holds the player lock and commits. Claiming again changes nothing."""
    if not get_settings().season_pass_enabled:
        raise Refused(409, "season_over")
    sid = shop.SEASON["id"]
    key = f"pass:{sid}:{track}:{level}"
    mine = await shop.claimed(session, player.id)
    if key in mine:
        return
    if level_of(await points(session, player.id)) < level:
        raise Refused(409, "level_not_reached")
    if track == "paid" and f"season_pass:{sid}" not in mine and not vip.active(player):   # VIP includes it (board 7)
        raise Refused(403, "pass_needed")
    reward = TRACKS[track][level - 1]
    kind = reward["kind"]
    if kind in ("case", "retry"):
        c, p = await _case_of(session, player, case_id)
        lost = bool(p and p.failed and not p.solved)
        if kind == "case":
            if p is not None and (p.unlocked or p.gifted or p.solved or p.failed):
                raise Refused(409, "already_open")
            if p is None:
                p = CaseProgress(player_id=player.id, case_id=c.id)
                session.add(p)
        else:
            if not lost:
                raise Refused(409, "not_lost")
            p.failed, p.attempts, p.proof_misses, p.finished_at, p.reveal_at, p.ranked = False, 0, 0, None, None, False
        p.unlocked, p.opened_at, p.last_tick_at = True, utcnow(), None
    if not await shop.claim(session, player.id, key, {"case": case_id} if case_id else None):
        return
    if kind == "coins":
        await add_coins(session, player, reward["n"], f"pass:{track}:{level}")
    elif kind == "tools":
        await tools.grant(session, player.id, reward["tool"], reward["n"], why="pass")
    elif kind == "look":
        if not await avatars.grant(session, player, avatars.BY_ID[reward["id"]], "pass"):
            await add_coins(session, player, reward["value"] // 2, f"pass_owned:{level}")   # owned already: half its price
    log.info("season reward level=%s track=%s kind=%s", level, track, kind)
