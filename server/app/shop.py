"""The Toman offers of the shop (boards «درآمد», 2 Dec 2026): detective_box, daily_offer, popular_bundle, season_pass,
vip_first_month and the ×2 of the first purchase of each coin pack. All are consumable in the store; every limit lives HERE.

A store has already taken the money when /v1/purchases/verify reaches this module, so a limit never swallows a payment:
a second daily offer of the same day, a bundle with too few unopened cases, a second season pass or a second «first
month» pays a fair substitute (coins, or half a month) instead.

Everything runs inside the caller's transaction under the player's row lock; once-only things are rows of `shop_claims`
(primary key player + key), inserted with ON CONFLICT DO NOTHING."""
from __future__ import annotations

import hashlib
import logging
from datetime import date, datetime, timedelta

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from sqlalchemy.ext.asyncio import AsyncSession

from . import content, economy as eco, gameclock, picks, tools, vip
from .casestats import solve_rate
from .models import CaseProgress, Player, Purchase, ShopClaim, utcnow
from .util import add_coins, ts

log = logging.getLogger("shop")

DAILY_CASES = 2
BUNDLE_CASES = 4
FALLBACK_COINS = {"daily_offer": 300, "popular_bundle": 600, "season_pass": 800}   # about 10 coins per 1,000 toman
VIP_AGAIN_DAYS = 15                       # a second «first month» (half price) gives half a month
STARTER_WINDOW_HOURS = 24               # how long the home page shows the starter pack (once per detective)
X2_PACKS = ("coins_small", "coins_medium", "coins_large")
SEASON = {"id": "azar1405", "title": "فصل آذر", "last_day": date(2026, 12, 21), "frame": "frame_m140509"}      # 30 Azar 1405


def season_open(today: date | None = None) -> bool:
    return (today or gameclock.calendar_day(content.now_local())) <= SEASON["last_day"]


def offer_day() -> str:
    """The daily offer changes at midnight, Tehran."""
    return content.today_str()


def offer_ends_at() -> int:
    now = content.now_local()
    end = (now + timedelta(days=1)).replace(hour=0, minute=0, second=0, microsecond=0)
    return int(end.timestamp())


def days_left() -> int:
    return max(0, (SEASON["last_day"] - gameclock.calendar_day(content.now_local())).days)


async def claim(session: AsyncSession, player_id: str, key: str, data: dict | None = None) -> bool:
    """True exactly once per player and key."""
    insert = pg_insert if session.get_bind().dialect.name == "postgresql" else sqlite_insert
    res = await session.execute(insert(ShopClaim).values(player_id=player_id, key=key, data=data or {}, created_at=utcnow())
                                .on_conflict_do_nothing(index_elements=["player_id", "key"]))
    return bool(res.rowcount)


async def claimed(session: AsyncSession, player_id: str) -> set[str]:
    return set((await session.scalars(select(ShopClaim.key).where(ShopClaim.player_id == player_id))).all())


async def bought(session: AsyncSession, player_id: str, product_id: str) -> bool:
    return await session.scalar(select(Purchase.id).where(
        Purchase.player_id == player_id, Purchase.product_id == product_id, Purchase.status == "granted").limit(1)) is not None


async def unopened(session: AsyncSession, player_id: str) -> list:
    """Archive cases (released nightly ones, not tonight's) this detective has never opened, solved or lost."""
    today = content.todays_case()
    pool = [c for c in content.opened() if today is None or c.id != today.id]
    rows = (await session.scalars(select(CaseProgress).where(CaseProgress.player_id == player_id)
                                  .execution_options(populate_existing=True))).all()
    used = {r.case_id for r in rows if r.unlocked or r.gifted or r.solved or r.failed}
    return [c for c in pool if c.id not in used]


async def daily_cases(session: AsyncSession, player_id: str) -> list:
    """Today's two, fixed per detective and day; a case he opened meanwhile is replaced by the next in his order."""
    day = offer_day()
    order = sorted(await unopened(session, player_id),
                   key=lambda c: hashlib.sha256(f"{day}:{player_id}:{c.id}".encode()).hexdigest())
    return order[:DAILY_CASES]


async def popular_cases(session: AsyncSession, player_id: str) -> list[tuple]:
    """(case, solve percent) of the four unopened cases most detectives solve; unknown percentages come last, newest first."""
    stats = await picks.case_stats(session)
    rows = [(c, solve_rate(stats.get(c.id, picks.CaseStat()))) for c in await unopened(session, player_id)]
    rows.sort(key=lambda r: (r[1] is None, -(r[1] or 0), -r[0].number))
    return rows[:BUNDLE_CASES]


def _case_row(c, pct: int | None = None) -> dict:
    return {"id": c.id, "title": c.data.get("title", ""), "cost": eco.archive_unlock_cost(c.data.get("difficulty")), "solve_pct": pct}


async def starter_window(session: AsyncSession, player_id: str, enabled: bool) -> dict:
    """The home page's countdown for the starter pack: it starts the first time the offers are asked for and never starts
    again. After it ends the pack stays in the shop; only the home card goes away. The caller commits."""
    if not enabled or await bought(session, player_id, "starter_pack"):
        return {"available": False, "ends_at": 0}
    await claim(session, player_id, "starter_window", {"ends": ts(utcnow() + timedelta(hours=STARTER_WINDOW_HOURS))})
    data = await session.scalar(select(ShopClaim.data).where(ShopClaim.player_id == player_id, ShopClaim.key == "starter_window"))
    ends = int((data or {}).get("ends", 0))
    return {"available": ends > ts(utcnow()), "ends_at": ends}


async def offers(session: AsyncSession, player: Player, enabled: bool) -> dict:
    mine = await claimed(session, player.id)
    daily = await daily_cases(session, player.id)
    popular = await popular_cases(session, player.id)
    x2 = {pid: f"x2:{pid}" not in mine and not await bought(session, player.id, pid) for pid in X2_PACKS}
    return {
        "enabled": enabled,
        "daily": {"available": enabled and f"daily_offer:{offer_day()}" not in mine and len(daily) == DAILY_CASES,
                  "cases": [_case_row(c) for c in daily], "ends_at": offer_ends_at()},
        "popular": {"available": enabled and len(popular) == BUNDLE_CASES,
                    "cases": [_case_row(c, p) for c, p in popular],
                    "coins_value": sum(eco.archive_unlock_cost(c.data.get("difficulty")) for c, _ in popular)},
        "box": {"available": enabled, "items": dict(eco.BOX_TOOLS)},
        "x2": x2,
        "vip_first": enabled and "vip_first_month" not in mine and not (player.vip_until and player.vip_until > utcnow()),
        "season": {"id": SEASON["id"], "title": SEASON["title"], "owned": f"season_pass:{SEASON['id']}" in mine or vip.active(player),
                   "available": enabled and season_open() and f"season_pass:{SEASON['id']}" not in mine and not vip.active(player),
                   "days_left": days_left()},
        "vip": {"active": vip.active(player), "full": vip.full_archive(player), "picks_left": await vip.picks_left(session, player),
                "picks": vip.PICKS},
        "starter_owned": await bought(session, player.id, "starter_pack"),
        "starter": await starter_window(session, player.id, enabled),
    }


async def _coins(session, player, amount: int, reason: str, grants: list) -> int:
    await add_coins(session, player, amount, reason)
    grants.append({"type": "coins", "amount": amount})
    return amount


async def _open_cases(session: AsyncSession, player_id: str, cases: list, grants: list) -> None:
    for c in cases:
        p = await session.scalar(select(CaseProgress).where(CaseProgress.player_id == player_id, CaseProgress.case_id == c.id))
        if p is None:
            p = CaseProgress(player_id=player_id, case_id=c.id)
            session.add(p)
        p.unlocked = True
    if cases:
        grants.append({"type": "cases", "ids": [c.id for c in cases]})


def _vip(player: Player, days: int, grants: list) -> None:
    start = player.vip_until if player.vip_until and player.vip_until > utcnow() else utcnow()
    player.vip_until = start + timedelta(days=days)
    if (player.client_build or 0) < vip.NEW_RULE_BUILD:     # that build's shop still promises the whole archive
        player.vip_full_until = player.vip_until
    grants.append({"type": "vip_until", "ts": ts(player.vip_until)})


async def grant_product(session: AsyncSession, player: Player, prod: eco.Product) -> tuple[int, list[dict]]:
    """Delivers one verified purchase. Returns (coins added, grant records). The caller holds the player lock and commits."""
    grants: list[dict] = []
    added = 0
    pid = prod.id
    if pid == "detective_box":
        for kind, n in eco.BOX_TOOLS.items():
            await tools.grant(session, player.id, kind, n, why="buy")
        grants.append({"type": "tools", "items": dict(eco.BOX_TOOLS)})
    elif pid == "daily_offer":
        cases = await daily_cases(session, player.id)
        if len(cases) == DAILY_CASES and await claim(session, player.id, f"daily_offer:{offer_day()}", {"cases": [c.id for c in cases]}):
            await _open_cases(session, player.id, cases, grants)
        else:
            added += await _coins(session, player, FALLBACK_COINS[pid], f"buy:{pid}", grants)
    elif pid == "popular_bundle":
        cases = [c for c, _ in await popular_cases(session, player.id)]
        await _open_cases(session, player.id, cases, grants)
        if len(cases) < BUNDLE_CASES:        # the share of the price the missing cases stand for
            added += await _coins(session, player, FALLBACK_COINS[pid] * (BUNDLE_CASES - len(cases)) // BUNDLE_CASES, f"buy:{pid}", grants)
    elif pid == "season_pass":
        if season_open() and await claim(session, player.id, f"season_pass:{SEASON['id']}"):
            grants.append({"type": "season_pass", "season": SEASON["id"]})
        else:
            added += await _coins(session, player, FALLBACK_COINS[pid], f"buy:{pid}", grants)
    elif pid == "vip_first_month":
        first = await claim(session, player.id, "vip_first_month")
        _vip(player, prod.vip_days if first else VIP_AGAIN_DAYS, grants)
    else:
        if prod.coins:
            first = pid in X2_PACKS and not await bought(session, player.id, pid) and await claim(session, player.id, f"x2:{pid}")
            added += await _coins(session, player, prod.coins, f"buy:{pid}", grants)
            if first:
                added += await _coins(session, player, prod.coins, f"x2:{pid}", grants)
        if prod.no_ads:
            player.no_ads = True
            grants.append({"type": "no_ads"})
        if prod.vip_days:
            _vip(player, prod.vip_days, grants)
    log.info("shop grant product=%s kinds=%s coins=%s", pid, ",".join(g["type"] for g in grants), added)
    return added, grants
