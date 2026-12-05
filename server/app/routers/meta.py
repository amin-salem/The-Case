"""Health check, remote config and analytics."""
from datetime import timedelta

from fastapi import APIRouter, Depends
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from .. import content, tools
from .. import economy as eco
from ..cache import TTLCache
from ..config import get_settings
from ..db import get_session
from ..models import Event, Player, utcnow
from ..schemas import EventsIn
from ..security import current_player
from ..services.remote_config import load_config
from ..util import from_ts

from ..version import VERSION

router = APIRouter(tags=["meta"])


@router.get("/health")
async def health(session: AsyncSession = Depends(get_session)):
    await session.execute(text("SELECT 1"))
    nightly, weekend = len(content.all_cases()), len(content.weekly_cases())
    # "cases" stays the nightly count (what it always meant); the weekend cases have their own number
    return {"ok": True, "cases": nightly, "nightly": nightly, "weekend": weekend, "version": VERSION}


_public = TTLCache("config_public", ttl=30, max_size=2)


def _economy() -> dict:
    weekly = content.current_weekly()
    return {"hint_costs": eco.HINT_COSTS, "unlock_cost": eco.UNLOCK_COST, "weekend_archive_cost": eco.WEEKEND_ARCHIVE_COST,
            "weekend_shows_per_chapter": eco.WEEKEND_SHOWS_PER_CHAPTER, "weekly_early_bonus": eco.WEEKLY_EARLY_BONUS, "weekend_liar_reward": eco.WEEKEND_LIAR_REWARD,
            "max_attempts": eco.MAX_ATTEMPTS, "ad_reward": eco.AD_REWARD, "ads_per_day": eco.AD_PER_DAY,
            "secure_reward": eco.SECURE_REWARD, "invite_reward": eco.INVITE_INVITER,
            "invite_new_player": eco.INVITE_NEW_PLAYER,
            "login_calendar": eco.LOGIN_CALENDAR, "login_envelope": [min(eco.LOGIN_ENVELOPE), max(eco.LOGIN_ENVELOPE)],
            "freeze_cost": eco.FREEZE_COST, "max_freezes": eco.MAX_FREEZES,
            "streak_badges": list(eco.STREAK_BADGES),
            "streak_milestones": list(eco.STREAK_MILESTONES),
            "streak_cosmetic_milestones": list(eco.STREAK_COSMETIC_MILESTONES),
            "friends": get_settings().friends_enabled, "gifts": get_settings().gifts_enabled,
            "tool_prices": dict(eco.TOOL_PRICES),   # the shop sells single tools (POST /v1/tools/single)
            "tool_kit": {"enabled": bool(get_settings().detective_tools_enabled and get_settings().tool_kit_enabled),
                         "price": tools.kit_price(get_settings().tool_kit_price), "singles": tools.kit_singles_total(),
                         "items": dict(tools.KIT)},
            "streak_repair": {"enabled": get_settings().streak_repair_enabled, "min_streak": eco.REPAIR_MIN_STREAK,
                              "base": eco.REPAIR_BASE, "per_day": eco.REPAIR_PER_DAY, "cap": eco.REPAIR_CAP},
            "riddles_per_day": eco.RIDDLES_PER_DAY, "riddle_free": eco.RIDDLE_FREE,
            "riddle_unlock_cost": eco.RIDDLE_UNLOCK_COST, "riddle_reward": eco.RIDDLE_REWARD,
            "riddle_seconds": eco.RIDDLE_SECONDS, "chest_coins": eco.CHEST_COINS,
            "chest_bonus": eco.CHEST_BONUS,
            "weekly_reward": eco.solve_reward(weekly.data.get("difficulty"), 3, live_weekend=True) if weekly else eco.WEEKLY_REWARD[3],
            "difficulty_policy": eco.difficulty_policy(),
            "ranks": [{"xp": x, "title": t} for x, t in eco.RANKS], "products": {
                k: {"coins": p.coins, "no_ads": p.no_ads, "kind": p.kind} for k, p in eco.PRODUCTS.items()}}


async def _public_pieces(now) -> dict:
    """What is the same for every player at this moment. Cached until the clock passes the next boundary (a case or
    chapter opening, midnight) or 30 s, so a new case shows up exactly on time."""
    async def build():
        return {"next_case_at": int(content.next_case_at(now).timestamp()), "notify": content.notify_plan(now),
                "upcoming": {"weekend": content.weekend_upcoming(now), "story": content.story_upcoming(now)},
                "economy": _economy(), "until": content.next_boundary(now)}
    return await _public.get_or_load("p", build, now_wall=now, valid_until_of=lambda v: v["until"])


@router.get("/v1/config")
async def config(session: AsyncSession = Depends(get_session)):
    """No login needed: forced update, maintenance, prices, game numbers."""
    cfg = await load_config(session)
    now = content.now_local()
    pieces = await _public_pieces(now)
    cfg.update({
        "server_time": int(now.timestamp()),
        "today": now.date().isoformat(),
        "next_case_at": pieces["next_case_at"],
        "notify": pieces["notify"],
        "upcoming": pieces["upcoming"],
        "economy": pieces["economy"],
    })
    return cfg


@router.post("/v1/events")
async def events(body: EventsIn, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    now = utcnow()
    for e in body.events:
        when = now
        if e.ts and 0 < e.ts < 4_000_000_000:
            t = from_ts(e.ts)
            if now - timedelta(days=7) < t <= now + timedelta(minutes=5):
                when = t
        session.add(Event(player_id=player.id, name=e.name, props=dict(list(e.props.items())[:20]), ts=when))
    await session.commit()
    return {"stored": len(body.events)}

