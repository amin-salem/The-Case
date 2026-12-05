"""«دوستان» (boards 9-11, 5 Dec 2026): a detective code, a request and an answer from the other side, and who may see whose
times. A friendship is two accepted rows; a request is one row that is not accepted yet. Every change happens under both
players' row locks, so two taps (or both sides asking at once) never make a third row or pass a limit."""
from __future__ import annotations

import logging

from sqlalchemy import and_, delete, func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from .db import lock_players
from .models import FriendLink, Player, utcnow

log = logging.getLogger("friends")

PREFIX = "KD-"
MAX_FRIENDS = 50
MAX_OUTGOING = 20          # requests waiting for an answer, sent by one detective
MAX_INCOMING = 30          # requests waiting for one detective's answer


class Refused(Exception):
    def __init__(self, status: int, code: str):
        self.status, self.code = status, code


def code_of(player: Player) -> str:
    return PREFIX + player.invite_code


def parse_code(text: str) -> str:
    """The invite code inside what was typed: «KD-4821», «kd 4821» or just the code."""
    t = "".join(ch for ch in (text or "").upper() if ch.isascii() and ch.isalnum())
    if t.startswith("KD") and len(t) > 6:
        t = t[2:]
    return t[:12]


def _reachable(p: Player | None) -> bool:
    return p is not None and not p.banned and p.hidden_at is None


async def _count(session, *conds) -> int:
    return int(await session.scalar(select(func.count()).select_from(FriendLink).where(*conds)) or 0)


async def friend_ids(session: AsyncSession, player_id: str) -> list[str]:
    return list((await session.scalars(select(FriendLink.friend_id).where(
        FriendLink.player_id == player_id, FriendLink.accepted.is_(True)).order_by(FriendLink.friend_id).limit(MAX_FRIENDS))).all())


async def incoming(session: AsyncSession, player_id: str) -> list[Player]:
    q = (select(Player).join(FriendLink, FriendLink.player_id == Player.id)
         .where(FriendLink.friend_id == player_id, FriendLink.accepted.is_(False),
                Player.banned.is_(False), Player.hidden_at.is_(None))
         .order_by(FriendLink.created_at, Player.id).limit(MAX_INCOMING))
    return list((await session.scalars(q)).all())


async def _link(session, a: str, b: str) -> FriendLink | None:
    return await session.get(FriendLink, (a, b), populate_existing=True)


async def _befriend(session, me: str, other: str) -> None:
    """Both directions accepted (the callers hold both locks and checked the limits)."""
    for a, b in ((me, other), (other, me)):
        row = await _link(session, a, b)
        if row is None:
            session.add(FriendLink(player_id=a, friend_id=b, accepted=True, created_at=utcnow()))
        else:
            row.accepted = True


async def _room(session, *ids: str) -> None:
    for pid in ids:
        if await _count(session, FriendLink.player_id == pid, FriendLink.accepted.is_(True)) >= MAX_FRIENDS:
            raise Refused(409, "friend_limit" if pid == ids[0] else "friend_unavailable")


async def _lock_pair(session: AsyncSession, me_id: str, other_id: str) -> dict:
    """The caller already holds its own row (current_player). Let it go first and take both in one ordered step:
    two detectives asking each other at once would otherwise wait on each other for ever (PostgreSQL deadlock)."""
    await session.commit()
    return await lock_players(session, [me_id, other_id])


async def request(session: AsyncSession, me: Player, text: str) -> str:
    """«درخواست»: sent | accepted (the other side had already asked) | already. Commits."""
    code = parse_code(text)
    other_id = await session.scalar(select(Player.id).where(Player.invite_code == code)) if code else None
    if other_id is None:
        raise Refused(404, "no_detective")
    if other_id == me.id:
        raise Refused(422, "own_code")
    locked = await _lock_pair(session, me.id, other_id)
    if me.id not in locked or not _reachable(locked.get(other_id)):
        raise Refused(404, "no_detective")
    mine, theirs = await _link(session, me.id, other_id), await _link(session, other_id, me.id)
    if mine is not None and mine.accepted:
        return "already"
    if theirs is not None:                       # he asked me first: that is a yes from both sides
        await _room(session, me.id, other_id)
        await _befriend(session, me.id, other_id)
        await session.commit()
        log.info("friend accepted via=request")
        return "accepted"
    if mine is not None:
        return "sent"
    await _room(session, me.id, other_id)
    if await _count(session, FriendLink.player_id == me.id, FriendLink.accepted.is_(False)) >= MAX_OUTGOING:
        raise Refused(409, "request_limit")
    if await _count(session, FriendLink.friend_id == other_id, FriendLink.accepted.is_(False)) >= MAX_INCOMING:
        raise Refused(409, "friend_unavailable")
    session.add(FriendLink(player_id=me.id, friend_id=other_id, accepted=False, created_at=utcnow()))
    await session.commit()
    log.info("friend request sent")
    return "sent"


async def answer(session: AsyncSession, me: Player, other_id: str, yes: bool) -> None:
    """«قبول» or ✕ on a request that was sent TO me. Answering twice is harmless. Commits."""
    if other_id == me.id or len(other_id) > 32:
        raise Refused(404, "no_request")
    await _lock_pair(session, me.id, other_id)
    theirs = await _link(session, other_id, me.id)
    if theirs is None:
        raise Refused(404, "no_request")
    if theirs.accepted:
        if yes:
            return
        raise Refused(404, "no_request")         # an answered friendship is not removed by a stale «رد»
    if yes:
        await _room(session, me.id, other_id)
        await _befriend(session, me.id, other_id)
    else:
        await session.delete(theirs)
    await session.commit()
    log.info("friend request answered yes=%s", yes)


async def forget(session: AsyncSession, ids: list[str]) -> None:
    """Rows that point AT a deleted account (its own rows go with the player_id tables). No commit."""
    await session.execute(delete(FriendLink).where(or_(FriendLink.player_id.in_(ids), FriendLink.friend_id.in_(ids))))
