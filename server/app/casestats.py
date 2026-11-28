"""Two honest numbers for the preview sheet of an archive case: solve percent and the typical solving time.

Both come only from real play and are hidden (None) below MIN_PLAYERS detectives. The percent reuses the shared
aggregate of «پیشنهاد برای تو» (picks.case_stats). The time is the median of the ranked solves of ONE case, read with
a count and an offset on ix_progress_rank, which SQLite and PostgreSQL both accept, and shared for 5 minutes per worker
(bounded: at most 256 cases).
"""
from __future__ import annotations

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from . import picks
from .cache import TTLCache
from .models import CaseProgress

_times = TTLCache("case_typical_time", ttl=300, max_size=256)


def solve_rate(stat: picks.CaseStat) -> int | None:
    if stat.players < picks.MIN_PLAYERS:
        return None
    return max(0, min(100, round(stat.solved * 100 / stat.players)))


async def typical_minutes(session: AsyncSession, case_id: str) -> int | None:
    async def load():
        P = CaseProgress
        where = (P.case_id == case_id, P.solved.is_(True), P.ranked.is_(True), P.seconds > 0)
        n = int(await session.scalar(select(func.count()).select_from(P).where(*where)) or 0)
        if n < picks.MIN_PLAYERS:
            return 0
        median = await session.scalar(select(P.seconds).where(*where).order_by(P.seconds).offset(n // 2).limit(1))
        return max(1, round(int(median or 0) / 60))
    return await _times.get_or_load(case_id, load) or None


async def numbers(session: AsyncSession, case_id: str) -> tuple[int | None, int | None]:
    """(solve percent, typical minutes)."""
    stat = (await picks.case_stats(session)).get(case_id, picks.CaseStat())
    return solve_rate(stat), await typical_minutes(session, case_id)
