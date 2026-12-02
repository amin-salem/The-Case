"""«دفتر کارآگاه» endpoints (rules in app/season.py). Every change is made under the player's row lock."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy.ext.asyncio import AsyncSession

from .. import season
from ..db import get_session, lock_players
from ..models import Player
from ..security import current_player

router = APIRouter(prefix="/v1/pass", tags=["pass"])


class LevelIn(BaseModel):
    level: int = Field(ge=1, le=season.LEVELS)


class ClaimIn(LevelIn):
    track: str = Field(pattern="^(free|paid)$")
    case_id: str | None = Field(default=None, max_length=16)


async def _out(session: AsyncSession, player: Player) -> dict:
    return await season.state(session, player) | {"coins": player.coins}


async def _change(session: AsyncSession, player: Player, action) -> dict:
    await lock_players(session, [player.id])
    try:
        await action()
    except season.Refused as e:
        await session.rollback()
        raise HTTPException(e.status, {"error": e.code})
    await session.commit()
    return await _out(session, player)


@router.get("")
async def get_pass(player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    return await _out(session, player)


@router.post("/level")
async def buy_level(body: LevelIn, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    return await _change(session, player, lambda: season.buy_level(session, player, body.level))


@router.post("/claim")
async def claim(body: ClaimIn, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    return await _change(session, player, lambda: season.claim(session, player, body.level, body.track, body.case_id))
