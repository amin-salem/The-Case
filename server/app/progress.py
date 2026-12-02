"""What a player's actions are worth beyond coins: one place every router reports to.

    gains = await progress.record(session, player, riddle_correct=1)

Counters go into today's MissionDay (daily missions watch them). Returns a Gains with what the
player earned right now, so the app can celebrate it. Call before commit.
"""
from __future__ import annotations

from dataclasses import dataclass, field

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from sqlalchemy.ext.asyncio import AsyncSession

from . import achievements, album, avatars, content, kikoja, missions, season, tools
from .config import get_settings
from . import economy as eco
from .models import MissionDay, Player, PlayerAchievement
from .services.remote_config import load_config
from .util import add_coins


@dataclass
class Gains:
    xp: int = 0
    rank_up: str | None = None
    warrants: int = 0
    missions_done: list[str] = field(default_factory=list)
    achievements: list[dict] = field(default_factory=list)
    avatars: list[dict] = field(default_factory=list)   # avatars/frames unlocked by a goal right now

    def is_empty(self) -> bool:
        return not (self.rank_up or self.warrants or self.missions_done or self.achievements or self.avatars)

    def out(self) -> dict:
        return {"xp": self.xp, "rank_up": self.rank_up, "warrants": self.warrants, "missions_done": self.missions_done,
                "achievements": self.achievements, "avatars": self.avatars}


def add_xp(player: Player, xp: int, gains: Gains) -> None:
    if xp <= 0:
        return
    before = eco.rank_of(player.xp or 0)
    player.xp = (player.xp or 0) + xp
    gains.xp += xp
    after = eco.rank_of(player.xp)
    if after > before:
        gains.rank_up = eco.RANKS[after][1]


async def mission_day(session: AsyncSession, player: Player, day: str | None = None, create: bool = True) -> MissionDay | None:
    day = day or content.mission_day_str()
    q = select(MissionDay).where(MissionDay.player_id == player.id, MissionDay.day == day)
    md = await session.scalar(q)
    if md is None and create:
        # two requests at once may both create it: insert-if-missing, then read it back
        dialect = session.bind.dialect.name if session.bind is not None else "sqlite"
        insert = pg_insert if dialect == "postgresql" else sqlite_insert
        await session.execute(insert(MissionDay).values(player_id=player.id, day=day, counts={}, claimed=False)
                              .on_conflict_do_nothing(index_elements=["player_id", "day"]))
        md = await session.scalar(q)
    return md


async def missions_of(session: AsyncSession, player: Player, day: str) -> list[missions.Mission]:
    """The three missions of `day` for this player (those who see «کی کجا؟» sometimes get it as the third)."""
    cfg = kikoja.config(await load_config(session))
    if kikoja.mission_open(cfg, player, day):
        return missions.for_day(day, kikoja=True)
    return missions.for_day(day)


def add_warrants(player: Player, n: int, gains: Gains) -> None:
    """Story-mode warrants «حکم بازرسی»: the caller commits."""
    if n > 0:
        player.warrants = (player.warrants or 0) + n
        gains.warrants += n


async def record(session: AsyncSession, player: Player, xp: int = 0, warrants: int = 0, **events: int) -> Gains:
    """xp: experience earned by this action (ranks). warrants: story warrants earned. events: counters for
    missions and achievements."""
    gains = Gains()
    add_xp(player, xp, gains)
    add_warrants(player, warrants, gains)
    events = {k: v for k, v in events.items() if v}
    if events:
        stats = dict(player.stats or {})
        for k, v in events.items():
            stats[k] = stats.get(k, 0) + v
        player.stats = stats  # a new dict, so the change is saved
        await _missions(session, player, events, gains)
    if events.get("case_solved"):
        await season.add(session, player.id, season.POINTS["case"] * events["case_solved"])
        await album.refresh_stat(session, player)  # completed album groups unlock the album frames below
    await check_achievements(session, player, gains)
    return gains


async def mission_event(session: AsyncSession, player: Player, **events: int) -> Gains:
    """Counts something for today's missions only: no experience, no lifetime stats, no achievements, no coins. Call before commit,
    under the player's row lock."""
    gains = Gains()
    await _missions(session, player, events, gains)
    await season.add(session, player.id, season.POINTS["kikoja"] * events.get("kikoja_solved", 0))
    return gains


def set_stat_max(player: Player, key: str, value: int) -> None:
    stats = dict(player.stats or {})
    if value > stats.get(key, 0):
        stats[key] = value
        player.stats = stats


async def check_achievements(session: AsyncSession, player: Player, gains: Gains) -> None:
    """Grants every achievement whose target is reached (rewards can lead to more, e.g. a rank)."""
    earned = set((await session.execute(select(PlayerAchievement.achievement_id).where(
        PlayerAchievement.player_id == player.id))).scalars().all())
    for _ in range(3):
        new = [a for a in achievements.ALL if a.id not in earned and a.value(player) >= a.target]
        if not new:
            break
        for a in new:
            earned.add(a.id)
            session.add(PlayerAchievement(player_id=player.id, achievement_id=a.id))
            if a.coins:
                await add_coins(session, player, a.coins, f"achievement:{a.id}")
            add_xp(player, a.xp, gains)
            row = {"id": a.id, "title": a.title, "coins": a.coins}
            drop = eco.TOOL_DROP_ACHIEVEMENTS.get(a.id)
            if drop and get_settings().detective_tools_enabled:  # a rare detective tool (app/tools.py), once: the row above is unique
                await tools.grant(session, player.id, drop, 1, why=f"achievement:{a.id}")
                row["tool"] = drop
            gains.achievements.append(row)
    if (player.stats or {}).get("achievements_earned") != len(earned):
        player.stats = {**(player.stats or {}), "achievements_earned": len(earned)}  # shown on the profile
    await avatars.check_goals(session, player, gains)


async def _missions(session: AsyncSession, player: Player, events: dict[str, int], gains: Gains) -> None:
    md = await mission_day(session, player)
    before = dict(md.counts or {})
    after = dict(before)
    for k, v in events.items():
        after[k] = after.get(k, 0) + v
    md.counts = after  # a new dict, so the change is saved
    for m in await missions_of(session, player, md.day):
        if before.get(m.event, 0) < m.target <= after.get(m.event, 0):
            gains.missions_done.append(m.title)
            await season.add(session, player.id, season.POINTS["mission"])
    # (until 17 Oct 2026 finishing all of a day's missions also paid a warrant; free warrants are scarce now)
