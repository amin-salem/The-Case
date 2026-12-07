"""«کی کجا؟» endpoints (rules in app/kikoja.py): three levels a day (easy free, medium and hard opened with coins), a new set
every day at 09:00 Tehran. Visible only when the remote config `kikoja` says so: to testers (Amin, 25 Nov 2026) or to everybody. Every change is made under the player's row lock, so two taps never pay twice,
count a mistake twice or give the reward twice. The answer never leaves before the puzzle is solved."""
from __future__ import annotations

import logging
from datetime import timedelta

from fastapi import APIRouter, Depends, HTTPException, Path, Query
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from .. import kikoja, kikoja_board, kikoja_log, progress
from ..db import get_session, lock_players
from ..models import KikojaRun, Player, utcnow
from ..security import current_player
from ..services.remote_config import load_config
from ..util import add_coins

router = APIRouter(prefix="/v1/kikoja", tags=["kikoja"])
LEVEL = Path(pattern="^(easy|medium|hard)$")
# 0 = today; 1..ARCHIVE_DAYS = a day of the archive (the same endpoints, the same rules; only the free level pays no coins back there)
BACK = Query(0, ge=0, le=kikoja.ARCHIVE_DAYS)
# the version of the game page in the app (kikoja.PAGE_VERSION): builds 109 and older send nothing, 110-116 send 2, 117+ send 3
PV = Query(1, ge=1, le=99)
log = logging.getLogger("kikoja")


class SeenIn(BaseModel):
    what: str = Field(pattern="^(guide|find)$")


class HintIn(BaseModel):
    kind: str = Field(pattern="^(time|pair)$")


class AccuseIn(BaseModel):
    who: int = Field(ge=0, le=15)
    lie: str = Field(min_length=1, max_length=8)
    con: str = Field(min_length=1, max_length=8)
    wit: list[str] = Field(default_factory=list, max_length=2)
    secs: int = Field(default=0, ge=0, le=10 * 3600)


async def _pick(session: AsyncSession, player: Player, level: str, back: int, cfg: dict, pv: int) -> dict | None:
    """The puzzle of this level and day for this app. Old pages get the classic pool. A new page gets the new pool, unless the
    detective already started that day's classic puzzle on an older build: then he keeps it (same mistakes, never a second reward)."""
    classic = kikoja.puzzle(level, back, cfg, modern=False)
    if pv < kikoja.MODERN_FROM:
        return classic
    new = kikoja.puzzle(level, back, cfg, pv=pv)
    if classic and new and classic["id"] != new["id"] and await _run(session, player, classic["id"], create=False):
        return classic
    return new


async def _setup(session: AsyncSession, player: Player, level: str, back: int = 0, pv: int = 1) -> dict:
    """The level's puzzle of today (or of an archive day) or a 404 the app reads as «no game for you»."""
    cfg = kikoja.config(await load_config(session))
    p = await _pick(session, player, level, back, cfg, pv) if kikoja.visible(cfg, player) else None
    if p is None:
        raise HTTPException(404, {"error": "no_kikoja"})
    return p


def _lp(level: str, p: dict, back: int, row: KikojaRun | None = None, **more) -> dict:
    """The properties every log row carries: where (level, puzzle, archive day) and how long after the first look (`t`, seconds)."""
    t = int((utcnow() - row.created_at).total_seconds()) if row is not None and row.created_at else None
    return {"level": level, "puzzle": p["id"], "back": back or None, "t": t, **more}


def _reopen_price(level: str, row: KikojaRun | None) -> int:
    """A level that was opened with coins includes one free «فرصت دوباره» (Amin, 7 Dec 2026); every other reopen has its price."""
    included = row is not None and row.unlocked and not row.reopened and kikoja.price_of(level) > 0
    return 0 if included else int(kikoja.PRICES["reopen"])


async def _run(session: AsyncSession, player: Player, pid: str, create: bool) -> KikojaRun | None:
    row = await session.scalar(select(KikojaRun).where(KikojaRun.player_id == player.id, KikojaRun.puzzle_id == pid))
    if row is None and create:
        row = KikojaRun(player_id=player.id, puzzle_id=pid, hints=[], proof=[])
        session.add(row)
        await session.flush()
    return row


def _open(level: str, row: KikojaRun | None) -> bool:
    """A free level is always open; a paid one only after its coins were taken (row.unlocked)."""
    return kikoja.price_of(level) == 0 or bool(row and row.unlocked)


def _need_open(level: str, row: KikojaRun) -> None:
    if not _open(level, row):
        raise HTTPException(403, {"error": "locked"})


def _meta(level: str, p: dict, row: KikojaRun | None) -> dict:
    """What every tile shows, locked or not: the house, how many suspects and hours, the price and how it went."""
    mistakes = row.mistakes if row else 0
    solved = bool(row and row.solved)
    return {"level": level, "id": p["id"], "title": p["title"], "house": p["house"],
            "place": kikoja.place_of(p)[0], "grid": kikoja.grid_of(p["house"]), "n": p["n"], "T": p["T"],
            "target": p["target"], "price": kikoja.price_of(level), "open": _open(level, row), "solved": solved,
            "failed": mistakes >= kikoja.MAX_MISTAKES and not solved, "stars": row.stars if row else 0,
            "reward": kikoja.REWARD if level in kikoja.REWARD_LEVELS else 0}


def _answer(player: Player, level: str, p: dict, row: KikojaRun | None, pv: int = 1) -> dict:
    mistakes = row.mistakes if row else 0
    hints = list(row.hints or []) if row else []
    meta = _meta(level, p, row)
    out = {"visible": True, "coins": player.coins, "prices": kikoja.PRICES | {"reopen": _reopen_price(level, row)}, "max_mistakes": kikoja.MAX_MISTAKES,
           "next_at": kikoja.next_open().isoformat(), **meta}
    if not meta["open"]:
        return out                      # a locked level shows only its tile: the statements stay on the server
    out |= {"puzzle": kikoja.public(p, pv >= kikoja.MODERN_FROM),
            "run": {"mistakes": mistakes, "hints": hints, "reopened": bool(row and row.reopened),
                    "solved": meta["solved"], "failed": meta["failed"], "stars": meta["stars"],
                    "secs": row.secs if row else 0, "paid": row.reward if row else 0},
            "hint_data": kikoja.hint_data(p, hints)}
    if row and row.solved:
        out["reveal"] = kikoja.reveal(p, list(row.proof or []))
    return out


@router.get("")
async def get_kikoja(pv: int = PV, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """The three tiles of today (no statements): the app's home card and the unlock sheet read this."""
    cfg = kikoja.config(await load_config(session))
    if not kikoja.visible(cfg, player):
        return {"visible": False}
    levels, solved_id = [], None
    for lv in kikoja.LEVELS:
        p = await _pick(session, player, lv, 0, cfg, pv)
        if p is not None:
            levels.append(_meta(lv, p, await _run(session, player, p["id"], create=False)))
            if solved_id is None and levels[-1]["solved"]:
                solved_id = p["id"]
    if not levels:
        return {"visible": False}
    seen_by = await kikoja_board.home(session, player, cfg, solved_id)
    if kikoja_log.first_time((player.id, "card")):
        kikoja_log.record(session, player.id, "kj_card")
        await kikoja_log.commit_quietly(session)
    return {"visible": True, "coins": player.coins, "next_at": kikoja.next_open().isoformat(), "levels": levels, **seen_by}


@router.get("/archive")
async def get_archive(pv: int = PV, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """The last ARCHIVE_DAYS days, newest first, three tiles each (no statements): the archive tab reads this. Same prices as today's."""
    cfg = kikoja.config(await load_config(session))
    if not kikoja.visible(cfg, player):
        return {"visible": False}
    today = kikoja.day()
    ids = [(b, lv, await _pick(session, player, lv, b, cfg, pv)) for b in range(1, kikoja.archive_days(cfg) + 1) for lv in kikoja.LEVELS]
    ids = [x for x in ids if x[2] is not None]
    rows = {}
    if ids:
        found = (await session.scalars(select(KikojaRun).where(KikojaRun.player_id == player.id, KikojaRun.puzzle_id.in_([p["id"] for _, _, p in ids])))).all()
        rows = {r.puzzle_id: r for r in found}
    days: dict[int, dict] = {}
    for b, lv, p in ids:
        d = days.setdefault(b, {"back": b, "date": (today - timedelta(days=b)).isoformat(), "levels": []})
        d["levels"].append(_meta(lv, p, rows.get(p["id"])))
    return {"visible": True, "coins": player.coins, "solved": sum(1 for _, _, p in ids if rows.get(p["id"]) and rows[p["id"]].solved),
            "total": len(ids), "days": [days[b] for b in sorted(days)]}


@router.get("/board")
async def get_board(level: str = Query("easy", pattern="^(easy|medium|hard)$"), scope: str = Query("all", pattern="^(all|friends)$"),
                    limit: int = Query(50, ge=1, le=100), offset: int = Query(0, ge=0, le=kikoja_board.WINDOW), pv: int = PV,
                    player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """Today's solvers of one level: plaques first, then time. Nothing is won here. `scope=friends`: me and my friends."""
    p = await _setup(session, player, level, 0, pv)
    row = await _run(session, player, p["id"], create=False)
    out = {"level": level, "next_at": kikoja.next_open().isoformat()}
    if scope == "friends":
        rows = await kikoja_board.friends_board(session, player, p["id"])
        return out | {"rows": rows, "me": next((r for r in rows if r["me"]), None), "total": len(rows), "next_offset": None}
    return out | await kikoja_board.board(session, player, p["id"], row, limit, offset)


@router.get("/streak")
async def get_streak(player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """My «کی کجا؟» days in a row, this week, four badges and how many puzzles I solved."""
    cfg = kikoja.config(await load_config(session))
    if not kikoja.visible(cfg, player):
        raise HTTPException(404, {"error": "no_kikoja"})
    return await kikoja_board.streak_page(session, player.id, cfg)


async def _result(session: AsyncSession, player: Player, row: KikojaRun | None, back: int) -> dict:
    """What the result page adds to a solved puzzle: experience, the day streak, the place and the friends' times."""
    if row is None or not row.solved:
        return {}
    return {"result": await kikoja_board.result(session, player, row, kikoja.config(await load_config(session)), back)}


@router.get("/{level}")
async def get_level(level: str = LEVEL, back: int = BACK, pv: int = PV, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    p = await _setup(session, player, level, back, pv)
    row = await _run(session, player, p["id"], create=False)
    if kikoja_log.first_time((player.id, p["id"], "view")):
        kikoja_log.record(session, player.id, "kj_view", **_lp(level, p, back, row, open=_open(level, row), solved=bool(row and row.solved) or None))
        await kikoja_log.commit_quietly(session)
    return _answer(player, level, p, row, pv) | await _result(session, player, row, back)


@router.post("/{level}/unlock")
async def unlock(level: str = LEVEL, back: int = BACK, pv: int = PV, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """Opens a paid level for today: the coins are taken once (a second tap, a retry or a race never pays twice)."""
    p = await _setup(session, player, level, back, pv)
    await lock_players(session, [player.id])
    row = await _run(session, player, p["id"], create=True)
    if not row.unlocked:
        price = kikoja.price_of(level)
        sib = kikoja.sibling_id(p["id"])          # the same day and level on another build of the app: opened there = paid already
        twin = await _run(session, player, sib, create=False) if sib != p["id"] else None
        if twin and twin.unlocked:
            price = 0
        if price:
            await add_coins(session, player, -price, "kikoja_unlock")
        row.unlocked, row.updated_at = True, utcnow()
        kikoja_log.record(session, player.id, "kj_unlock", **_lp(level, p, back, row, price=price))
        log.info("kikoja unlock player=%s puzzle=%s level=%s price=%s", player.id[:6], p["id"], level, price)
    await session.commit()
    return _answer(player, level, p, row, pv)


@router.post("/{level}/hint")
async def hint(body: HintIn, level: str = LEVEL, back: int = BACK, pv: int = PV, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """Buys a hint once per puzzle; asking again for a bought hint is free (a reload never pays twice)."""
    p = await _setup(session, player, level, back, pv)
    await lock_players(session, [player.id])
    row = await _run(session, player, p["id"], create=True)
    _need_open(level, row)
    if row.solved or row.mistakes >= kikoja.MAX_MISTAKES:
        raise HTTPException(409, {"error": "closed"})
    hints = list(row.hints or [])
    if body.kind not in hints:
        await add_coins(session, player, -int(kikoja.PRICES[body.kind]), "kikoja_hint")
        row.hints, row.updated_at = [*hints, body.kind], utcnow()
        kikoja_log.record(session, player.id, "kj_hint", **_lp(level, p, back, row, kind=body.kind, price=int(kikoja.PRICES[body.kind])))
        log.info("kikoja hint player=%s puzzle=%s kind=%s", player.id[:6], p["id"], body.kind)
    await session.commit()
    return _answer(player, level, p, row, pv)


@router.post("/{level}/accuse")
async def accuse(body: AccuseIn, level: str = LEVEL, back: int = BACK, pv: int = PV, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """The accusation: the thief, his false statement, the statement that contradicts it and, when the contradiction alone does not
    clear the other speaker, the witness statements. A wrong one costs a mistake and says which step to redo; only the first wrong
    «who» of a run is free (Amin, 7 Dec 2026). The row lock above makes two taps at once one free miss and one real one."""
    p = await _setup(session, player, level, back, pv)
    await lock_players(session, [player.id])
    row = await _run(session, player, p["id"], create=True)
    _need_open(level, row)
    if row.solved:
        raise HTTPException(409, {"error": "already_solved"})
    if row.mistakes >= kikoja.MAX_MISTAKES:
        raise HTTPException(409, {"error": "failed"})
    step = kikoja.judge(p, body.who, body.lie, body.con, body.wit)
    if step is not None:
        free = step == "who" and not row.free_who_used
        if free:
            row.free_who_used = True
        else:
            row.mistakes += 1
        row.updated_at = utcnow()
        kikoja_log.record(session, player.id, "kj_wrong", **_lp(level, p, back, row, step=step, mistakes=row.mistakes, hints=len(row.hints or []) or None,
                                                              free=free or None))
        if row.mistakes >= kikoja.MAX_MISTAKES:
            kikoja_log.record(session, player.id, "kj_fail", **_lp(level, p, back, row, mistakes=row.mistakes))
        await session.commit()
        log.info("kikoja wrong player=%s puzzle=%s step=%s mistakes=%s free=%s", player.id[:6], p["id"], step, row.mistakes, free)
        return _answer(player, level, p, row, pv) | {"ok": False, "step": step, "free": free}
    row.solved, row.proof, row.secs = True, [body.lie, body.con, sorted(set(body.wit))], min(body.secs, kikoja.MAX_SECS)
    row.stars = kikoja.stars_for(row.mistakes, list(row.hints or []), row.reopened)
    paid = 0
    twin = await _run(session, player, kikoja.sibling_id(p["id"]), create=False) if kikoja.sibling_id(p["id"]) != p["id"] else None
    if row.stars == 3 and not row.reopened and row.reward == 0 and level in kikoja.REWARD_LEVELS and back == 0 and not (twin and twin.reward):   # the archive pays plaques, never coins
        paid = kikoja.REWARD
        row.reward = paid
        await add_coins(session, player, paid, "kikoja_win")
    row.updated_at = utcnow()
    day = kikoja.day().isoformat()
    # experience by plaque: today's puzzle only, once per detective and day (whichever level comes first); the archive gives none
    if back == 0 and await session.scalar(select(KikojaRun.id).where(KikojaRun.player_id == player.id, KikojaRun.xp_day == day)) is None:
        row.xp, row.xp_day = kikoja_board.XP[row.stars], day
    kikoja_log.record(session, player.id, "kj_solve", **_lp(level, p, back, row, stars=row.stars, secs=row.secs, mistakes=row.mistakes,
                                                          hints=len(row.hints or []) or None, paid=paid or None, reopened=row.reopened or None, xp=row.xp or None))
    gains = await progress.mission_event(session, player, kikoja_solved=1)   # the daily mission: only a real, first solve gets here
    if row.xp:
        progress.add_xp(player, row.xp, gains)
        await progress.check_achievements(session, player, gains)      # a new rank has its badge, like after a case
    await session.commit()
    log.info("kikoja solved player=%s puzzle=%s level=%s stars=%s paid=%s xp=%s", player.id[:6], p["id"], level, row.stars, paid, row.xp)
    return _answer(player, level, p, row, pv) | {"ok": True, "gains": gains.out()} | await _result(session, player, row, back)


@router.post("/{level}/reopen")
async def reopen(level: str = LEVEL, back: int = BACK, pv: int = PV, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """After three mistakes: opens the file again for coins, or free once when the level itself was paid (one star at most, no reward)."""
    p = await _setup(session, player, level, back, pv)
    await lock_players(session, [player.id])
    row = await _run(session, player, p["id"], create=True)
    _need_open(level, row)
    if row.solved or row.mistakes < kikoja.MAX_MISTAKES:
        raise HTTPException(409, {"error": "not_failed"})
    price = _reopen_price(level, row)
    if price:
        await add_coins(session, player, -price, "kikoja_reopen")
    row.mistakes, row.reopened, row.updated_at = 0, True, utcnow()
    kikoja_log.record(session, player.id, "kj_reopen", **_lp(level, p, back, row, price=price))
    await session.commit()
    log.info("kikoja reopen player=%s puzzle=%s price=%s", player.id[:6], p["id"], price)
    return _answer(player, level, p, row, pv)


@router.post("/{level}/seen")
async def seen(body: SeenIn, level: str = LEVEL, back: int = BACK, pv: int = PV, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """The page showed the first-time guide, or the detective pinned two statements that need an impossible walk. A log row only
    (admin report): nothing is earned, once per detective, puzzle and kind (per worker), and only for an opened puzzle."""
    p = await _setup(session, player, level, back, pv)
    row = await _run(session, player, p["id"], create=False)
    if _open(level, row) and kikoja_log.first_time((player.id, p["id"], body.what)):
        kikoja_log.record(session, player.id, "kj_guide" if body.what == "guide" else "kj_find", **_lp(level, p, back, row))
        await kikoja_log.commit_quietly(session)
    return {"ok": True}
