"""«هدیه به دوست» (board 8, 5 Dec 2026): a detective who solved a nightly case pays coins for a gift code; the friend who
enters the code gets that case open for good without paying.

Money rules, all under row locks:
- one waiting (not yet used) gift per sender and case: asking again returns the same code and takes nothing;
- the app's request id is unique per sender, so a retry after a lost answer never pays twice;
- a code is used once (one conditional UPDATE); the same friend sending it again gets the same answer;
- against made-up accounts: the sender must have solved the case, be secured or at least GIFT_MIN_AGE_HOURS old and
  sends at most SENDS_PER_DAY a day; a friend receives at most RECEIVES_PER_WEEK a week; never to the same phone.

The gift is kept as `case_progress.gifted`, not `unlocked`, so a friend who gets tonight's case still plays it ranked."""
from __future__ import annotations

import logging
from datetime import timedelta

from sqlalchemy import func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from . import content, economy as eco
from .db import lock_players
from .models import CaseProgress, Gift, Player, utcnow
from .security import random_code
from .util import add_coins

log = logging.getLogger("gifts")

PREFIX = "HD-"
CODE_LEN = 8
GIFT_MIN_AGE_HOURS = 72
SENDS_PER_DAY = 5
RECEIVES_PER_WEEK = 5
CHOICES = 30


class Refused(Exception):
    def __init__(self, status: int, code: str, **extra):
        self.status, self.code, self.extra = status, code, extra


def price_of(case) -> int:
    """The archive price of the same difficulty, so a gift is never a cheaper way to open a case."""
    return eco.archive_unlock_cost(case.data.get("difficulty"))


def parse_code(text: str) -> str:
    t = "".join(ch for ch in (text or "").upper() if ch.isascii() and ch.isalnum())
    if t.startswith("HD") and len(t) == CODE_LEN + 2:
        t = t[2:]
    return t[:12]


def shown(code: str) -> str:
    return PREFIX + code


def _case(case_id: str):
    """Only released nightly cases can be a gift (never a weekend case, a story chapter or the intro)."""
    c = content.by_id(case_id)
    return c if c is not None and content.opens_at(c) <= content.now_local() else None


def eligible_account(p: Player) -> bool:
    return bool(p.email or p.phone_hash) or p.created_at <= utcnow() - timedelta(hours=GIFT_MIN_AGE_HOURS)


async def solved_cases(session: AsyncSession, player_id: str) -> list:
    """The cases he can give, newest solve first."""
    ids = (await session.scalars(select(CaseProgress.case_id).where(
        CaseProgress.player_id == player_id, CaseProgress.solved.is_(True))
        .order_by(CaseProgress.finished_at.desc(), CaseProgress.id.desc()).limit(200))).all()
    return [c for i in ids if (c := _case(i)) is not None][:CHOICES]


async def waiting(session: AsyncSession, sender_id: str, case_id: str) -> Gift | None:
    return await session.scalar(select(Gift).where(
        Gift.player_id == sender_id, Gift.case_id == case_id, Gift.redeemed_by.is_(None)).order_by(Gift.id).limit(1))


async def quote(session: AsyncSession, player: Player, case_id: str | None) -> dict:
    choices = await solved_cases(session, player.id)
    c = next((x for x in choices if x.id == case_id), None) if case_id else (choices[0] if choices else None)
    if case_id and c is None:                    # solved long ago: still giftable though not in the short list
        found = _case(case_id)
        if found is not None and await _solved(session, player.id, case_id):
            c = found
    if c is None:
        return {"case": None, "choices": []}
    g = await waiting(session, player.id, c.id)
    return {"case": {"id": c.id, "title": c.data.get("title", ""), "scene": c.data.get("scene", "")},
            "price": price_of(c), "code": shown(g.code) if g else None,
            "choices": [{"id": x.id, "title": x.data.get("title", "")} for x in choices]}


async def _solved(session, player_id: str, case_id: str) -> bool:
    return await session.scalar(select(CaseProgress.id).where(
        CaseProgress.player_id == player_id, CaseProgress.case_id == case_id, CaseProgress.solved.is_(True))) is not None


async def buy(session: AsyncSession, player: Player, case_id: str, request_id: str, expected_price: int) -> tuple[Gift, int]:
    """Returns (gift, coins taken now). Commits."""
    player = (await lock_players(session, [player.id]))[player.id]
    again = await session.scalar(select(Gift).where(Gift.player_id == player.id, Gift.request_id == request_id))
    if again is not None:
        if again.case_id != case_id:
            raise Refused(409, "request_reused")
        return again, 0
    c = _case(case_id)
    if c is None or not await _solved(session, player.id, case_id):
        raise Refused(409, "gift_not_solved")
    held = await waiting(session, player.id, case_id)
    if held is not None:
        return held, 0
    if not eligible_account(player):
        raise Refused(403, "gift_new_account")
    since = utcnow() - timedelta(days=1)
    sent = await session.scalar(select(func.count()).select_from(Gift).where(Gift.player_id == player.id, Gift.created_at > since))
    if int(sent or 0) >= SENDS_PER_DAY:
        raise Refused(409, "gift_send_limit")
    price = price_of(c)
    if expected_price != price:
        raise Refused(409, "price_changed", cost=price)
    if player.coins < price:
        raise Refused(402, "not_enough_coins", need=price)
    await add_coins(session, player, -price, f"gift:{c.id}")
    g = Gift(player_id=player.id, case_id=c.id, code=random_code(CODE_LEN), request_id=request_id, price=price, created_at=utcnow())
    session.add(g)
    await session.commit()
    log.info("gift bought case=%s price=%d", c.id, price)
    return g, price


async def redeem(session: AsyncSession, player: Player, text: str):
    """Opens the case of the code for this detective. Returns the case. Commits."""
    code = parse_code(text)
    player = (await lock_players(session, [player.id]))[player.id]
    g = await session.scalar(select(Gift).where(Gift.code == code).execution_options(populate_existing=True)) if code else None
    c = _case(g.case_id) if g is not None else None
    if g is None or c is None:
        raise Refused(404, "no_gift")
    if g.redeemed_by == player.id:
        return c
    if g.player_id == player.id:
        raise Refused(409, "own_gift")
    if g.redeemed_by is not None:
        raise Refused(409, "gift_used")
    sender = await session.get(Player, g.player_id)
    if sender is None or sender.banned:
        raise Refused(404, "no_gift")
    if sender.device_id and sender.device_id == player.device_id:
        log.info("gift refused why=same_device")
        raise Refused(409, "gift_same_phone")
    since = utcnow() - timedelta(days=7)
    got = await session.scalar(select(func.count()).select_from(Gift).where(Gift.redeemed_by == player.id, Gift.redeemed_at > since))
    if int(got or 0) >= RECEIVES_PER_WEEK:
        raise Refused(409, "gift_receive_limit")
    p = await session.scalar(select(CaseProgress).where(CaseProgress.player_id == player.id, CaseProgress.case_id == c.id)
                             .execution_options(populate_existing=True))
    if p is not None and (p.unlocked or p.gifted or p.solved or p.failed):
        raise Refused(409, "gift_already_open")     # the code stays good for somebody else
    took = (await session.execute(update(Gift).where(Gift.id == g.id, Gift.redeemed_by.is_(None))
                                  .values(redeemed_by=player.id, redeemed_at=utcnow())
                                  .execution_options(synchronize_session=False))).rowcount
    if not took:
        await session.rollback()
        raise Refused(409, "gift_used")
    if p is None:
        p = CaseProgress(player_id=player.id, case_id=c.id, opened_at=utcnow())
        session.add(p)
    p.gifted = True
    await session.commit()
    log.info("gift redeemed case=%s", c.id)
    return c
