"""What the shop offers this detective right now (rules in app/shop.py). Buying goes through /v1/purchases/verify."""
from __future__ import annotations

from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from .. import shop
from ..config import get_settings
from ..db import get_session
from ..models import Player
from ..security import current_player

router = APIRouter(prefix="/v1/shop", tags=["shop"])


@router.get("/offers")
async def offers(player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    out = await shop.offers(session, player, get_settings().shop_offers_enabled)
    await session.commit()          # the starter window starts on the first look
    return out
