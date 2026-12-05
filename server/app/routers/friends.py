"""«دوستان» and «هدیه به دوست» (rules in app/friends.py and app/gifts.py). FRIENDS_ENABLED / GIFTS_ENABLED switch them off."""
from fastapi import APIRouter, Depends, HTTPException, Path, Query
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from .. import avatars, friends, gifts
from ..config import get_settings
from ..db import get_session
from ..models import CaseProgress, Player
from ..security import current_player

router = APIRouter(prefix="/v1", tags=["friends"])

COMPARE_ROWS = 5


class CodeIn(BaseModel):
    code: str = Field(min_length=1, max_length=24)


class GiftIn(BaseModel):
    case_id: str = Field(min_length=1, max_length=16)
    request_id: str = Field(pattern="^[A-Za-z0-9_-]{8,24}$")
    expected_price: int = Field(ge=0, le=100_000)


def _friends_on() -> None:
    if not get_settings().friends_enabled:
        raise HTTPException(503, "friends_disabled")


def _gifts_on() -> None:
    if not get_settings().gifts_enabled:
        raise HTTPException(503, "gifts_disabled")


def _face(p: Player) -> dict:
    return {"pid": p.id, "nickname": p.nickname, "avatar_id": avatars.avatar_key(p), "avatar_frame": avatars.frame_key(p)}


async def _state(session: AsyncSession, player: Player) -> dict:
    return {"code": friends.code_of(player), "friends": len(await friends.friend_ids(session, player.id)),
            "requests": [_face(p) for p in await friends.incoming(session, player.id)]}


@router.get("/friends", dependencies=[Depends(_friends_on)])
async def my_friends(player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    return await _state(session, player)


@router.post("/friends/request", dependencies=[Depends(_friends_on)])
async def ask(body: CodeIn, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    try:
        status = await friends.request(session, player, body.code)
    except friends.Refused as e:
        raise HTTPException(e.status, e.code)
    return {"status": status, **await _state(session, player)}


async def _answer(pid: str, yes: bool, player: Player, session: AsyncSession) -> dict:
    try:
        await friends.answer(session, player, pid, yes)
    except friends.Refused as e:
        raise HTTPException(e.status, e.code)
    return await _state(session, player)


@router.post("/friends/{pid}/accept", dependencies=[Depends(_friends_on)])
async def accept(pid: str = Path(max_length=32), player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    return await _answer(pid, True, player, session)


@router.post("/friends/{pid}/reject", dependencies=[Depends(_friends_on)])
async def reject(pid: str = Path(max_length=32), player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    return await _answer(pid, False, player, session)


@router.get("/friends/compare/{case_id}", dependencies=[Depends(_friends_on)])
async def compare(case_id: str = Path(max_length=16), player: Player = Depends(current_player),
                  session: AsyncSession = Depends(get_session)):
    """Times on a case the asker has solved himself: his own row and the friends who solved it (ranked solves only)."""
    mine = await session.scalar(select(CaseProgress).where(
        CaseProgress.player_id == player.id, CaseProgress.case_id == case_id, CaseProgress.solved.is_(True)))
    if mine is None:
        raise HTTPException(409, "case_not_solved")
    ids = await friends.friend_ids(session, player.id)
    rows = (await session.execute(
        select(Player, CaseProgress.stars, CaseProgress.seconds).join(CaseProgress, CaseProgress.player_id == Player.id)
        .where(Player.id.in_(ids), Player.banned.is_(False), Player.hidden_at.is_(None), CaseProgress.case_id == case_id,
               CaseProgress.solved.is_(True), CaseProgress.ranked.is_(True))
        .order_by(CaseProgress.stars.desc(), CaseProgress.seconds, Player.id))).all()
    entries = [(pl, int(st), int(secs), False) for pl, st, secs in rows]
    me = (player, int(mine.stars), int(mine.seconds), True)
    at = sum(1 for e in entries if (-e[1], e[2]) <= (-me[1], me[2]))
    entries.insert(at, me)
    start = max(0, min(at - 2, len(entries) - COMPARE_ROWS))          # a short window that always holds my row
    out = [{**_face(pl), "stars": st, "seconds": secs, "me": own, "behind": start + i > at}
           for i, (pl, st, secs, own) in enumerate(entries[start:start + COMPARE_ROWS])]
    return {"rows": out if rows else []}


def _refused(e: gifts.Refused) -> HTTPException:
    return HTTPException(e.status, {"error": e.code, **e.extra} if e.extra else e.code)


@router.get("/gifts/quote", dependencies=[Depends(_gifts_on)])
async def gift_quote(case_id: str | None = Query(None, max_length=16), player: Player = Depends(current_player),
                     session: AsyncSession = Depends(get_session)):
    return await gifts.quote(session, player, case_id)


@router.post("/gifts", dependencies=[Depends(_gifts_on)])
async def gift_buy(body: GiftIn, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    try:
        g, paid = await gifts.buy(session, player, body.case_id, body.request_id, body.expected_price)
    except gifts.Refused as e:
        raise _refused(e)
    coins = await session.scalar(select(Player.coins).where(Player.id == g.player_id))
    return {"code": gifts.shown(g.code), "paid": paid, "coins": int(coins or 0)}


@router.post("/gifts/redeem", dependencies=[Depends(_gifts_on)])
async def gift_redeem(body: CodeIn, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    try:
        c = await gifts.redeem(session, player, body.code)
    except gifts.Refused as e:
        raise _refused(e)
    return {"case_id": c.id, "title": c.data.get("title", "")}
