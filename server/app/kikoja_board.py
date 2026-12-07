"""«کی کجا؟» seen by others (Amin, 7 Dec 2026): today's board per level (plaques, then time), the friends' results, the day streak
and its badges, and the experience a solve gives. Nothing here pays coins and nothing here touches the weekly board or its prizes.

Everything is read from kikoja_runs (no second source of truth). Today's puzzle can only be solved today, so a board is simply
«who solved this puzzle»; an archive day never shows one. Lists are bounded and cached per worker for a few seconds."""
from __future__ import annotations

from datetime import date, timedelta

from sqlalchemy import and_, func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from . import anticheat as ac
from . import avatars, friends, kikoja
from .cache import TTLCache
from .config import get_settings
from .models import KikojaRun, Player

XP = {3: 15, 2: 10, 1: 5}     # experience by plaque (gold, silver, bronze), once per detective and day
MIN_SECS = 10                 # a «solve» faster than this is not a result anybody is compared with
WINDOW = 200                  # places a board shows at most
MAX_RUNS = 1000               # solved runs one detective's streak page reads at most (newest first)
FRIEND_ROWS = 5               # friends on the result page
WEEK = "شیدسچپج"              # Saturday first
_boards = TTLCache("kikoja_board", ttl=20, max_size=16)
_solvers = TTLCache("kikoja_solvers", ttl=30, max_size=8)
_ORDER = (KikojaRun.stars.desc(), KikojaRun.secs.asc(), KikojaRun.id.asc())


def _conds(pid: str) -> list:
    return [KikojaRun.puzzle_id == pid, KikojaRun.solved.is_(True), KikojaRun.secs >= MIN_SECS, ac.visible_player()]


def _face(pl: Player, stars: int, secs: int) -> dict:
    return {"pid": pl.id, "nickname": pl.nickname, "avatar_id": avatars.avatar_key(pl), "avatar_frame": avatars.frame_key(pl),
            "stars": int(stars), "secs": int(secs)}


def _joined(*cols):
    return select(*cols).select_from(KikojaRun).join(Player, Player.id == KikojaRun.player_id)


async def _load(session: AsyncSession, pid: str) -> dict:
    rows = (await session.execute(_joined(Player, KikojaRun.stars, KikojaRun.secs).where(*_conds(pid)).order_by(*_ORDER).limit(WINDOW))).all()
    total = int(await session.scalar(_joined(func.count(KikojaRun.id)).where(*_conds(pid))) or 0)
    return {"rows": [_face(pl, st, secs) | {"rank": i + 1} for i, (pl, st, secs) in enumerate(rows)], "total": total}


async def place(session: AsyncSession, player: Player, row: KikojaRun | None) -> int:
    """My place among the solvers of this puzzle right now (0 = not on the board)."""
    if row is None or not row.solved or row.secs < MIN_SECS or not ac.is_visible(player):
        return 0
    ahead = or_(KikojaRun.stars > row.stars, and_(KikojaRun.stars == row.stars, KikojaRun.secs < row.secs),
                and_(KikojaRun.stars == row.stars, KikojaRun.secs == row.secs, KikojaRun.id < row.id))
    return int(await session.scalar(_joined(func.count(KikojaRun.id)).where(*_conds(row.puzzle_id), ahead)) or 0) + 1


async def board(session: AsyncSession, player: Player, pid: str, row: KikojaRun | None, limit: int, offset: int) -> dict:
    got = await _boards.get_or_load(pid, lambda: _load(session, pid))
    rank = await place(session, player, row)
    if 0 < rank <= WINDOW and not any(r["pid"] == player.id for r in got["rows"]):     # I solved it after this worker's copy
        got = await _load(session, pid)
        _boards.put_sync(pid, got)
    page = [r | {"me": r["pid"] == player.id} for r in got["rows"][offset:offset + limit]]
    me = _face(player, row.stars, row.secs) | {"rank": rank, "me": True} if rank else None
    return {"rows": page, "me": me, "total": max(got["total"], rank), "next_offset": offset + limit if offset + limit < len(got["rows"]) else None}


async def friends_board(session: AsyncSession, player: Player, pid: str) -> list[dict]:
    """Me and the friends who solved this puzzle, best first (at most friends.MAX_FRIENDS + 1)."""
    ids = await friends.friend_ids(session, player.id) if get_settings().friends_enabled else []
    rows = (await session.execute(_joined(Player, KikojaRun.stars, KikojaRun.secs).where(
        KikojaRun.puzzle_id == pid, KikojaRun.solved.is_(True), KikojaRun.player_id.in_([player.id, *ids]),
        or_(Player.id == player.id, and_(Player.banned.is_(False), Player.hidden_at.is_(None), KikojaRun.secs >= MIN_SECS)))
        .order_by(*_ORDER))).all()
    return [_face(pl, st, secs) | {"rank": i + 1, "me": pl.id == player.id} for i, (pl, st, secs) in enumerate(rows)]


async def solvers_today(session: AsyncSession, cfg: dict) -> int:
    """How many detectives solved any of today's puzzles (both pools, each detective once)."""
    ids = sorted({p["id"] for lv in kikoja.LEVELS for modern in (True, False) if (p := kikoja.puzzle(lv, 0, cfg, modern)) is not None})

    async def load() -> int:
        return int(await session.scalar(_joined(func.count(func.distinct(KikojaRun.player_id))).where(
            KikojaRun.puzzle_id.in_(ids), KikojaRun.solved.is_(True), ac.visible_player())) or 0)
    return await _solvers.get_or_load(tuple(ids), load) if ids else 0


# ---- the day streak -----------------------------------------------------------------------------------------------------------
def solved_days(rows, cfg: dict) -> set[date]:
    """The days on which the day's OWN puzzle was solved. `rows`: (puzzle id, when it was solved). An archive solve is no day."""
    first = kikoja.first_day(cfg)
    return {d for pid, at in rows if (d := first + timedelta(days=int(pid[1:4]) - 1)) == kikoja.day(at)}


def streak_of(days: set[date], today: date) -> int:
    """Days in a row up to today; a day that is still open does not break it."""
    d, n = today if today in days else today - timedelta(days=1), 0
    while d in days:
        d, n = d - timedelta(days=1), n + 1
    return n


def best_of(days: set[date]) -> int:
    return max((streak_of(days, d) for d in days), default=0)


async def _runs(session: AsyncSession, player_id: str) -> list:
    """Solved runs, newest first. A solved run is never changed again, so `updated_at` is the moment of the solve."""
    return list((await session.execute(select(KikojaRun.puzzle_id, KikojaRun.updated_at, KikojaRun.stars, KikojaRun.secs).where(
        KikojaRun.player_id == player_id, KikojaRun.solved.is_(True)).order_by(KikojaRun.id.desc()).limit(MAX_RUNS))).all())


async def streak(session: AsyncSession, player_id: str, cfg: dict) -> int:
    return streak_of(solved_days([(r[0], r[1]) for r in await _runs(session, player_id)], cfg), kikoja.day())


async def streak_page(session: AsyncSession, player_id: str, cfg: dict) -> dict:
    runs = await _runs(session, player_id)
    days, today = solved_days([(r[0], r[1]) for r in runs], cfg), kikoja.day()
    saturday = today - timedelta(days=(today.weekday() + 2) % 7)
    week = [saturday + timedelta(days=i) for i in range(7)]
    return {"streak": streak_of(days, today), "solved": len(runs),
            "week": [{"name": WEEK[i], "done": d in days, "today": d == today} for i, d in enumerate(week)],
            "badges": [{"id": "week", "title": "هفت روز پشت‌سرهم", "got": best_of(days) >= 7},
                       {"id": "hard", "title": "اولین معمای سخت", "got": any(r[0][0] == "h" for r in runs)},
                       {"id": "clean", "title": "ده بار سه پلاک", "got": sum(1 for r in runs if r[2] == 3) >= 10},
                       {"id": "fast", "title": "زیر یک دقیقه", "got": any(MIN_SECS <= r[3] < 60 for r in runs)}]}


# ---- what the home card and the result page add -------------------------------------------------------------------------------
async def home(session: AsyncSession, player: Player, cfg: dict, solved_id: str | None) -> dict:
    """The flame and the one line of the home card. `solved_id`: the puzzle the player is compared with his friends on."""
    circle = await friends_board(session, player, solved_id) if solved_id else []
    return {"streak": await streak(session, player.id, cfg), "solvers": await solvers_today(session, cfg),
            "friends_rank": next((r["rank"] for r in circle if r["me"]), 0) if len(circle) > 1 else 0}


async def result(session: AsyncSession, player: Player, row: KikojaRun, cfg: dict, back: int) -> dict:
    out = {"xp": row.xp, "streak": await streak(session, player.id, cfg), "rank": 0, "total": 0, "faster": 0, "friends": []}
    if back:
        return out
    rank = await place(session, player, row)
    if rank:
        total, slower = (await session.execute(_joined(func.count(KikojaRun.id), func.count(KikojaRun.id).filter(KikojaRun.secs > row.secs))
                                               .where(*_conds(row.puzzle_id)))).one()
        out |= {"rank": rank, "total": int(total), "faster": round(100 * int(slower) / max(1, int(total)))}
    circle = await friends_board(session, player, row.puzzle_id)
    at = next((i for i, r in enumerate(circle) if r["me"]), 0)
    start = max(0, min(at - 2, len(circle) - FRIEND_ROWS))         # a short window that always holds my row
    if len(circle) > 1:
        out["friends"] = [{k: r[k] for k in ("rank", "nickname", "secs", "me")} for r in circle[start:start + FRIEND_ROWS]]
    return out
