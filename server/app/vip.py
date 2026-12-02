"""«کارآگاه ویژه» since 2 Dec 2026 (board 7): ten archive cases of the detective's choice in any 30 days, instead of the
whole archive. Whoever was VIP before keeps the whole archive until the end of what he had bought (players.vip_full_until),
and so does a month bought on an app build that still promises it. A pick is a row of shop_claims; the caller of `use`
holds the player lock."""
from __future__ import annotations

from datetime import timedelta

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from .models import Player, ShopClaim, utcnow

PICKS = 10
WINDOW_DAYS = 30
NEW_RULE_BUILD = 111          # the first app build that describes the ten cases


def active(p: Player) -> bool:
    return bool(p.vip_until and p.vip_until > utcnow())


def full_archive(p: Player) -> bool:
    return bool(p.vip_full_until and p.vip_full_until > utcnow())


async def picks_left(session: AsyncSession, p: Player) -> int:
    if not active(p) or full_archive(p):
        return 0
    used = await session.scalar(select(func.count()).select_from(ShopClaim).where(
        ShopClaim.player_id == p.id, ShopClaim.key.like("vippick:%"), ShopClaim.created_at > utcnow() - timedelta(days=WINDOW_DAYS)))
    return max(0, PICKS - int(used or 0))
