"""Admin panel: a web page at /admin/ui and read-only JSON under /admin/api (header X-Admin-Key).
Actions (gift, broadcast, ban) are the existing /admin/gifts and /admin/players/{id}/ban calls."""
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from pathlib import Path

from fastapi import APIRouter, Depends, HTTPException, Query
from fastapi.responses import FileResponse, HTMLResponse
from pydantic import BaseModel, Field
from sqlalchemy import case, func, or_, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from .. import content
from ..config import get_settings
from ..cache import TTLCache
from ..services import bazaar_reviews
from ..services import case_reset
from ..services import duplicates as duplicates_service
from ..services import app_update as app_update_service
from ..services import promo as promo_service
from ..services import purge as purge_service
from ..services import real_users
from ..services import economy_report as economy_service
from ..services import funnel as funnel_service
from ..services import health as health_service
from ..db import get_session
from ..models import (AdminLog, CaseProgress, CoinLog, Event, InboxItem, MissionDay, Player, PlayerAchievement,
                      Purchase, StoryProgress, utcnow)
from ..security import require_admin
from ..services.ratelimit import limiter
from ..util import ts
from ..version import VERSION


def install_group(source: str | None) -> str:
    """Which store an installer package name means: «bazaar», «myket» or «other» (empty, unknown, sideloaded)."""
    return {"com.farsitel.bazaar": "bazaar", "ir.mservices.market": "myket"}.get((source or "").strip(), "other")

page_router = APIRouter(tags=["admin"])
router = APIRouter(prefix="/admin/api", tags=["admin"], dependencies=[Depends(require_admin)])

_PAGE = Path(__file__).resolve().parent.parent / "admin_page.html"


@page_router.get("/admin/ui", response_class=HTMLResponse, include_in_schema=False)
async def page() -> HTMLResponse:
    # the page holds no data: it asks for the admin key and then calls /admin/api
    return HTMLResponse(_PAGE.read_text(encoding="utf-8"), headers={"Cache-Control": "no-store"})


_FONTS = Path(__file__).resolve().parent.parent / "fonts"
_FONT_NAMES = {"Vazirmatn-Regular.ttf", "Vazirmatn-Bold.ttf", "Vazirmatn-Black.ttf"}


@page_router.get("/static/fonts/{name}", include_in_schema=False)
async def font(name: str):
    """The panel uses the same font as the game (a fixed list of three files, nothing else is served)."""
    if name not in _FONT_NAMES:
        raise HTTPException(404, "no_font")
    return FileResponse(_FONTS / name, media_type="font/ttf", headers={"Cache-Control": "public, max-age=604800"})


def _event_text(e) -> str:
    """«کی کجا؟» steps read as a sentence (app/kikoja_log.py); every other event keeps its name."""
    if e.name.startswith("kj_"):
        from ..kikoja_log import label
        return "کی کجا؟ · " + label(e.name, e.props or {})
    return f"رویداد {e.name}"


def _day(dt: datetime) -> str:
    return dt.replace(tzinfo=timezone.utc).astimezone(content.now_local().tzinfo).date().isoformat()


def _title(case_id: str) -> str:
    c = content.by_id(case_id) or content.weekly_by_id(case_id)
    t = (c.data.get("title") if c and isinstance(c.data, dict) else None) or ""
    return f"{case_id} {t}".strip()


async def _nicknames(session: AsyncSession, ids) -> dict:
    ids = {i for i in ids if i}
    if not ids:
        return {}
    rows = (await session.execute(select(Player.id, Player.nickname).where(Player.id.in_(ids)))).all()
    return {pid: nick for pid, nick in rows}


@router.get("/overview")
async def overview(days: int = Query(14, ge=1, le=60), session: AsyncSession = Depends(get_session)):
    now = utcnow()
    since = now - timedelta(days=days + 1)
    series: dict[str, dict] = {}
    for i in range(days):
        d = _day(now - timedelta(days=days - 1 - i))
        series[d] = {"day": d, "new": 0, "opened": 0, "solved": 0, "failed": 0, "purchases": 0,
                     "coins_in": 0, "coins_out": 0, "active": set()}

    def put(dt, key, n=1):
        d = series.get(_day(dt)) if dt else None
        if d is not None:
            d[key] += n
        return d

    for (t,) in (await session.execute(select(Player.created_at).where(Player.created_at >= since))).all():
        put(t, "new")
    for pid, opened, fin, solved, failed in (await session.execute(
            select(CaseProgress.player_id, CaseProgress.opened_at, CaseProgress.finished_at, CaseProgress.solved,
                   CaseProgress.failed).where(or_(CaseProgress.opened_at >= since, CaseProgress.finished_at >= since)))).all():
        d = put(opened, "opened")
        if d is not None:
            d["active"].add(pid)
        if fin and (solved or failed):
            d = put(fin, "solved" if solved else "failed")
            if d is not None:
                d["active"].add(pid)
    for pid, t, amount in (await session.execute(
            select(CoinLog.player_id, CoinLog.at, CoinLog.amount).where(CoinLog.at >= since))).all():
        d = put(t, "coins_in" if amount > 0 else "coins_out", abs(amount))
        if d is not None:
            d["active"].add(pid)
    for pid, t in (await session.execute(select(Event.player_id, Event.ts).where(Event.ts >= since))).all():
        d = series.get(_day(t))
        if d is not None:
            d["active"].add(pid)
    for (t,) in (await session.execute(select(Purchase.created_at).where(
            Purchase.created_at >= since, Purchase.status == "granted"))).all():
        put(t, "purchases")
    out = []
    for d in series.values():
        d["active"] = len(d["active"])
        out.append(d)

    async def count(stmt) -> int:
        return int(await session.scalar(stmt) or 0)

    totals = {
        "players": await count(select(func.count()).select_from(Player)),
        "active_24h": await count(select(func.count()).select_from(Player).where(Player.last_seen >= now - timedelta(days=1))),
        "active_7d": await count(select(func.count()).select_from(Player).where(Player.last_seen >= now - timedelta(days=7))),
        "secured": await count(select(func.count()).select_from(Player).where(or_(Player.email.is_not(None), Player.phone_hash.is_not(None)))),
        "banned": await count(select(func.count()).select_from(Player).where(Player.banned.is_(True))),
        "cases_solved": await count(select(func.count()).select_from(CaseProgress).where(CaseProgress.solved.is_(True))),
        "coins_in_circulation": int(await session.scalar(select(func.coalesce(func.sum(Player.coins), 0))) or 0),
    }
    versions = [{"version": v or "؟", "build": int(b or 0), "players": int(n)} for v, b, n in (await session.execute(
        select(Player.client_version, Player.client_build, func.count()).group_by(Player.client_version, Player.client_build)
        .order_by(func.count().desc()).limit(30))).all()]
    sources = {"bazaar": 0, "myket": 0, "other": 0}
    for src, n in (await session.execute(select(Player.install_source, func.count()).group_by(Player.install_source))).all():
        sources[install_group(src)] += int(n)
    return {"days": out, "totals": totals, "versions": versions, "install_sources": sources}


@router.get("/feed")
async def feed(limit: int = Query(60, ge=1, le=200), session: AsyncSession = Depends(get_session)):
    """The latest things players did, newest first (merged from the tables that already record them)."""
    items: list[dict] = []
    n = limit
    for p in (await session.execute(select(Player).order_by(Player.created_at.desc()).limit(n))).scalars().all():
        items.append({"t": ts(p.created_at), "kind": "signup", "pid": p.id, "text": "حساب تازه ساخت"})
    for x in (await session.execute(select(CaseProgress).order_by(CaseProgress.opened_at.desc()).limit(n))).scalars().all():
        items.append({"t": ts(x.opened_at), "kind": "open", "pid": x.player_id, "text": f"پرونده را باز کرد: {_title(x.case_id)}"})
    for x in (await session.execute(select(CaseProgress).where(CaseProgress.finished_at.is_not(None))
                                    .order_by(CaseProgress.finished_at.desc()).limit(n))).scalars().all():
        if x.solved:
            items.append({"t": ts(x.finished_at), "kind": "solved", "pid": x.player_id,
                          "text": f"حل کرد: {_title(x.case_id)} — {x.stars}★، {x.seconds}ث، {x.hints} سرنخ، {x.attempts} اتهام اشتباه"})
        elif x.failed:
            items.append({"t": ts(x.finished_at), "kind": "failed", "pid": x.player_id, "text": f"شکست خورد: {_title(x.case_id)}"})
    for c in (await session.execute(select(CoinLog).order_by(CoinLog.id.desc()).limit(n))).scalars().all():
        items.append({"t": ts(c.at), "kind": "coins", "pid": c.player_id, "text": f"سکه {c.amount:+d} ({c.reason}) → {c.balance}"})
    for x in (await session.execute(select(Purchase).order_by(Purchase.id.desc()).limit(n))).scalars().all():
        items.append({"t": ts(x.created_at), "kind": "purchase", "pid": x.player_id, "text": f"خرید {x.product_id} ({x.status}"
                      + (f": {(x.raw or {}).get('reason')}" if x.status != "granted" and (x.raw or {}).get("reason") else "") + ")"})
    for e in (await session.execute(select(Event).order_by(Event.id.desc()).limit(n))).scalars().all():
        items.append({"t": ts(e.ts), "kind": "event", "pid": e.player_id, "text": _event_text(e)})
    items.sort(key=lambda i: i["t"] or 0, reverse=True)
    items = items[:limit]
    nick = await _nicknames(session, {i["pid"] for i in items})
    for i in items:
        i["nick"] = nick.get(i["pid"], "")
    return items


_SORTS = {"last_seen": Player.last_seen, "created": Player.created_at, "created_asc": Player.created_at, "coins": Player.coins,
          "solved": Player.cases_solved, "stars": Player.stars_total, "streak": Player.streak}


@router.get("/players")
async def players(q: str = Query("", max_length=60), sort: str = "last_seen", limit: int = Query(40, ge=1, le=200),
                  offset: int = Query(0, ge=0), only_banned: bool = False,
                  segment: str = Query("all", pattern="^(all|real|tried|empty|duplicate|excluded)$"),
                  session: AsyncSession = Depends(get_session)):
    """The player list. `segment` filters by real_users.SEGMENTS; every row says which segment it is in."""
    col = _SORTS.get(sort, Player.last_seen)
    dup = await real_users.duplicate_ids(session)
    stmt = select(Player)
    if q:
        stmt = stmt.where(or_(Player.nickname.contains(q), Player.invite_code == q.upper(), Player.id.startswith(q),
                              Player.device_id == q, Player.email == q.lower()))
    if only_banned:
        stmt = stmt.where(Player.banned.is_(True))
    if segment != "all":
        stmt = stmt.where(real_users.where_segment(segment, list(dup)))
    total = int(await session.scalar(select(func.count()).select_from(stmt.subquery())) or 0)
    order = col.asc() if sort == "created_asc" else col.desc()
    rows = (await session.execute(stmt.order_by(order, Player.id).limit(limit).offset(offset))).scalars().all()
    lab = await real_users.label_rows(session, list(rows), dup)
    # signup number (1 = the first player ever): the same order as the ID card (created_at, then id)
    members = {}
    if rows:
        numbered = select(Player.id, func.row_number().over(order_by=(Player.created_at, Player.id)).label("n")).subquery()
        members = {pid: int(n) for pid, n in (await session.execute(
            select(numbered.c.id, numbered.c.n).where(numbered.c.id.in_([p.id for p in rows])))).all()}
    return {"total": total, "items": [{
        "member_no": members.get(p.id, 0), "hidden": p.hidden_at is not None,
        "id": p.id, "nickname": p.nickname, "coins": p.coins, "solved": p.cases_solved, "stars": p.stars_total,
        "streak": p.streak, "secured": bool(p.email or p.phone_hash), "banned": p.banned, "app_version": p.client_build or p.app_version,
        "segment": lab[p.id]["segment"], "dup_reason": lab[p.id]["reason"],
        "created": ts(p.created_at), "last_seen": ts(p.last_seen)} for p in rows]}


@router.get("/real-users")
async def real_users_summary(session: AsyncSession = Depends(get_session)):
    """READ ONLY. How many rows are real people and how many are throw-away (see services/real_users.py)."""
    return await real_users.summary(session)


class PurgeIn(BaseModel):
    ids: list[str] | None = Field(None, max_length=200)  # None = the first 200 candidates
    confirm: bool = False


@router.get("/purge-preview")
async def purge_preview(session: AsyncSession = Depends(get_session)):
    """READ ONLY. Accounts that are certainly worth nothing (services/purge.py) and why."""
    return await purge_service.preview(session)


@router.post("/purge")
async def purge_apply(body: PurgeIn, session: AsyncSession = Depends(get_session)):
    """Deletes accounts from the preview (each re-checked under its lock). Needs confirm=true; 200 rows at most."""
    if not body.confirm:
        raise HTTPException(422, "confirm_needed")
    if body.ids is not None and any(not isinstance(i, str) or not 0 < len(i) <= 32 for i in body.ids):
        raise HTTPException(422, "bad_ids")
    from ..services.ratelimit import enforce
    await enforce("admin_purge", "all")
    return await purge_service.apply(session, body.ids)


class PromoIn(BaseModel):
    case_id: str = Field(..., min_length=1, max_length=16)
    hours: int = Field(promo_service.DEFAULT_HOURS, ge=promo_service.MIN_HOURS, le=promo_service.MAX_HOURS)


class AppUpdateIn(BaseModel):
    latest_version: int = Field(..., ge=1, le=99999)
    min_version: int = Field(1, ge=1, le=99999)
    confirm_block: bool = False
    update_url: str | None = Field(None, max_length=300)
    update_bonus_coins: int | None = Field(None, ge=0, le=300)


class PromoEndIn(BaseModel):
    case_id: str = Field(..., min_length=1, max_length=16)


@router.get("/app-update")
async def app_update_view(session: AsyncSession = Depends(get_session)):
    """READ ONLY. The update notice values and how many active players would see the banner or be blocked."""
    return await app_update_service.view(session)


@router.post("/app-update")
async def app_update_save(body: AppUpdateIn, session: AsyncSession = Depends(get_session)):
    """Save latest_version / min_version (and optionally update_url). Blocking players needs confirm_block."""
    from ..services.ratelimit import enforce
    await enforce("admin_app_update", "all")
    return await app_update_service.save(session, body.latest_version, body.min_version, body.confirm_block, body.update_url,
                                        body.update_bonus_coins)


@router.get("/promo")
async def promo_list(session: AsyncSession = Depends(get_session)):
    """READ ONLY. Promo case windows (free to open for a new detective), newest first."""
    return {"items": await promo_service.listing(session), "default_hours": promo_service.DEFAULT_HOURS,
            "max_active": promo_service.MAX_ACTIVE}


@router.get("/promo/impact")
async def promo_impact(session: AsyncSession = Depends(get_session)):
    """READ ONLY. For every promo window: signups, free opens, solves and buyers (see services/promo.impact)."""
    return {"items": await promo_service.impact(session)}


@router.post("/promo")
async def promo_start(body: PromoIn, session: AsyncSession = Depends(get_session)):
    """Start (or restart) a free window for one archive case. A new detective = an account younger than 3 days."""
    from ..services.ratelimit import enforce
    await enforce("admin_promo", "all")
    new = await promo_service.start(session, body.case_id, body.hours)
    return {"ok": True, "window": new, "items": await promo_service.listing(session)}


@router.post("/promo/end")
async def promo_end(body: PromoEndIn, session: AsyncSession = Depends(get_session)):
    from ..services.ratelimit import enforce
    await enforce("admin_promo", "all")
    ended = await promo_service.end(session, body.case_id)
    return {"ok": True, "ended": ended, "items": await promo_service.listing(session)}


@router.get("/duplicate-accounts")
async def duplicate_accounts(limit: int = Query(50, ge=1, le=200), offset: int = Query(0, ge=0, le=200),
                             session: AsyncSession = Depends(get_session)):
    """READ ONLY. Device ids shared by 2+ player rows (one person counted twice), at most 200 groups, plus the numbers."""
    return await duplicates_service.groups(session, limit, offset)


class DupIn(BaseModel):
    ids: list[str] = Field(..., min_length=1, max_length=100)
    confirm: bool = False


class ConfirmIn(BaseModel):
    confirm: bool = False


def _dup_ids_ok(ids: list[str]) -> None:
    if any(not isinstance(i, str) or not 0 < len(i) <= 32 for i in ids):
        raise HTTPException(422, "bad_ids")


@router.get("/duplicate-accounts/hidden")
async def duplicate_hidden(session: AsyncSession = Depends(get_session)):
    """READ ONLY. The hidden duplicate rows and the day each is deleted for good."""
    return await duplicates_service.hidden_list(session)


@router.post("/duplicate-accounts/hide")
async def duplicate_hide(body: DupIn, session: AsyncSession = Depends(get_session)):
    """Hide duplicate guest rows of one device (never the last row of a device, never a secured row or one with a purchase).
    Reversible for 30 days; needs confirm=true."""
    if not body.confirm:
        raise HTTPException(422, "confirm_needed")
    _dup_ids_ok(body.ids)
    from ..services.ratelimit import enforce
    await enforce("admin_dups", "all")
    return await duplicates_service.hide(session, body.ids)


@router.post("/duplicate-accounts/restore")
async def duplicate_restore(body: DupIn, session: AsyncSession = Depends(get_session)):
    _dup_ids_ok(body.ids)
    from ..services.ratelimit import enforce
    await enforce("admin_dups", "all")
    return await duplicates_service.restore(session, body.ids)


@router.post("/duplicate-accounts/purge-hidden")
async def duplicate_purge_hidden(body: ConfirmIn, session: AsyncSession = Depends(get_session)):
    """Delete for good the rows hidden 30+ days ago that nobody used since. Needs confirm=true."""
    if not body.confirm:
        raise HTTPException(422, "confirm_needed")
    from ..services.ratelimit import enforce
    await enforce("admin_dups", "all")
    return await duplicates_service.purge_expired(session)


@router.get("/duplicate-accounts/summary")
async def duplicate_accounts_summary(session: AsyncSession = Depends(get_session)):
    return await duplicates_service.summary(session)


@router.get("/players/{player_id}")
async def player(player_id: str, session: AsyncSession = Depends(get_session)):
    p = await session.get(Player, player_id)
    if p is None:
        raise HTTPException(404, "no_player")
    same_device = (await session.execute(select(Player.id, Player.nickname, Player.created_at).where(
        Player.device_id == p.device_id, Player.id != p.id).limit(20))).all()
    prog = (await session.execute(select(CaseProgress).where(CaseProgress.player_id == p.id)
                                  .order_by(CaseProgress.opened_at.desc()))).scalars().all()
    story = (await session.execute(select(StoryProgress).where(StoryProgress.player_id == p.id))).scalars().all()
    ach = (await session.execute(select(PlayerAchievement).where(PlayerAchievement.player_id == p.id))).scalars().all()
    days = (await session.execute(select(MissionDay).where(MissionDay.player_id == p.id)
                                  .order_by(MissionDay.day.desc()).limit(14))).scalars().all()
    timeline: list[dict] = []
    for c in (await session.execute(select(CoinLog).where(CoinLog.player_id == p.id).order_by(CoinLog.id.desc()).limit(150))).scalars():
        timeline.append({"t": ts(c.at), "kind": "coins", "text": f"سکه {c.amount:+d} ({c.reason}) → {c.balance}"})
    for x in prog:
        timeline.append({"t": ts(x.opened_at), "kind": "open", "text": f"باز کرد: {_title(x.case_id)}"})
        if x.finished_at:
            timeline.append({"t": ts(x.finished_at), "kind": "solved" if x.solved else "failed",
                             "text": f"{'حل' if x.solved else 'شکست'}: {_title(x.case_id)} — {x.stars}★، {x.seconds}ث"})
    for x in (await session.execute(select(Purchase).where(Purchase.player_id == p.id))).scalars():
        timeline.append({"t": ts(x.created_at), "kind": "purchase", "text": f"خرید {x.product_id} ({x.status}"
                      + (f": {(x.raw or {}).get('reason')}" if x.status != "granted" and (x.raw or {}).get("reason") else "") + ")"})
    for x in (await session.execute(select(InboxItem).where(InboxItem.player_id == p.id).order_by(InboxItem.id.desc()).limit(30))).scalars():
        timeline.append({"t": ts(x.created_at), "kind": "inbox", "text": f"پیام: {x.title}" + (" (دریافت شد)" if x.claimed_at else "")})
    for a in ach:
        timeline.append({"t": ts(a.at), "kind": "achievement", "text": f"دستاورد {a.achievement_id}"})
    for e in (await session.execute(select(Event).where(Event.player_id == p.id).order_by(Event.id.desc()).limit(80))).scalars():
        timeline.append({"t": ts(e.ts), "kind": "event", "text": _event_text(e)})
    timeline.sort(key=lambda i: i["t"] or 0, reverse=True)
    return {
        "player": {"id": p.id, "nickname": p.nickname, "email": p.email, "phone_last4": p.phone_last4 if p.phone_hash else None, "device_id": p.device_id, "coins": p.coins,
                   "xp": p.xp, "streak": p.streak, "best_streak": p.best_streak, "solved": p.cases_solved,
                   "stars": p.stars_total, "warrants": p.warrants, "no_ads": p.no_ads, "vip_until": ts(p.vip_until),
                   "banned": p.banned, "tester": p.tester, "app_version": p.app_version, "invite_code": p.invite_code,
                   "referred_by": p.referred_by, "client": {
                       "version": p.client_version, "build": p.client_build, "platform": p.platform,
                       "os_version": p.os_version, "device_model": p.device_model, "reported": ts(p.client_at)},
                   "created": ts(p.created_at), "last_seen": ts(p.last_seen),
                   "stats": p.stats or {}},
        "same_device": [{"id": i, "nickname": n, "created": ts(c)} for i, n, c in same_device],
        "cases": [{"case": x.case_id, "title": _title(x.case_id), "solved": x.solved, "failed": x.failed, "stars": x.stars,
                   "hints": x.hints, "attempts": x.attempts, "seconds": x.seconds, "active_seconds": x.active_seconds,
                   "seen": len(x.seen or []), "opened": ts(x.opened_at)} for x in prog],
        "story": [{"season": s.season, "chapter": s.chapter, "solved": s.solved, "stars": s.stars} for s in story],
        "missions": [{"day": d.day, "counts": d.counts, "chest": d.claimed} for d in days],
        "timeline": timeline[:250],
    }


@router.get("/cases")
async def cases(session: AsyncSession = Depends(get_session)):
    """Per case: how many opened it, solved, failed, averages, and who the players accuse first."""
    agg = {}
    for cid, n, s, f, stars, secs, hints, att in (await session.execute(
            select(CaseProgress.case_id, func.count(),
                   func.sum(case((CaseProgress.solved.is_(True), 1), else_=0)),
                   func.sum(case((CaseProgress.failed.is_(True), 1), else_=0)),
                   func.avg(CaseProgress.stars), func.avg(CaseProgress.seconds), func.avg(CaseProgress.hints),
                   func.avg(CaseProgress.attempts)).group_by(CaseProgress.case_id))).all():
        agg[cid] = (n, s, f, stars, secs, hints, att)
    first = defaultdict(dict)
    for cid, sid, n in (await session.execute(select(CaseProgress.case_id, CaseProgress.first_accused, func.count())
                                              .where(CaseProgress.first_accused.is_not(None))
                                              .group_by(CaseProgress.case_id, CaseProgress.first_accused))).all():
        first[cid][sid] = n
    out = []
    for c in list(content.all_cases()) + list(content.weekly_cases()):
        n, s, f, stars, secs, hints, att = agg.get(c.id, (0, 0, 0, None, None, None, None))
        names = {x["id"]: x.get("name", x["id"]) for x in c.data.get("suspects", [])} if isinstance(c.data, dict) else {}
        top = sorted(first.get(c.id, {}).items(), key=lambda kv: -kv[1])[:3]
        out.append({"id": c.id, "title": _title(c.id), "opens": content.opens_at(c).isoformat(), "opened": int(n or 0),
                    "solved": int(s or 0), "failed": int(f or 0),
                    "avg_stars": round(float(stars), 2) if stars is not None else None,
                    "avg_seconds": round(float(secs)) if secs is not None else None,
                    "avg_hints": round(float(hints), 2) if hints is not None else None,
                    "avg_wrong": round(float(att), 2) if att is not None else None,
                    "first_guess": [{"suspect": names.get(k, k), "n": v, "culprit": k == c.culprit} for k, v in top]})
    return out


@router.get("/money")
async def money(days: int = Query(30, ge=1, le=90), session: AsyncSession = Depends(get_session)):
    since = utcnow() - timedelta(days=days)
    by_day: dict[str, dict] = defaultdict(lambda: defaultdict(int))
    by_product: dict[str, int] = defaultdict(int)
    for pid, t, status in (await session.execute(select(Purchase.product_id, Purchase.created_at, Purchase.status)
                                                 .where(Purchase.created_at >= since))).all():
        if status == "granted":
            by_day[_day(t)][pid] += 1
            by_product[pid] += 1
    earned: dict[str, int] = defaultdict(int)
    spent: dict[str, int] = defaultdict(int)
    for amount, reason in (await session.execute(select(CoinLog.amount, CoinLog.reason).where(CoinLog.at >= since))).all():
        (earned if amount > 0 else spent)[reason.split(":")[0]] += abs(amount)
    return {"purchases_by_day": {d: dict(v) for d, v in sorted(by_day.items())}, "purchases_by_product": dict(by_product),
            "coins_earned_by_reason": dict(sorted(earned.items(), key=lambda kv: -kv[1])),
            "coins_spent_by_reason": dict(sorted(spent.items(), key=lambda kv: -kv[1]))}


@router.get("/health")
async def health(session: AsyncSession = Depends(get_session)):
    db_ok = True
    try:
        await session.execute(text("SELECT 1"))
    except Exception:
        db_ok = False
    today = content.todays_case()
    return {"server_version": VERSION, "db_ok": db_ok, "now": content.now_local().isoformat(),
            "today_case": today.id if today else None, "nightly_cases": len(content.all_cases()),
            "weekly_cases": len(content.weekly_cases()),
            "rate_limit": await limiter.admin_summary() if get_settings().rate_limit else {"enabled": False}}


@router.get("/runtime")
async def runtime():
    """What THIS worker did in the last minute (CPU, event-loop lag, database connections in use, requests in flight, 5xx).
    There are several workers: ask a few times, `pid` tells them apart. See docs/operations.md «Capacity»."""
    from ..services import runtime_stats
    return runtime_stats.STATS.snapshot()


_funnel_cache = TTLCache("admin_funnel", ttl=60, max_size=8)


@router.get("/funnel")
async def funnel_report(days: int = Query(30, ge=1, le=funnel_service.MAX_DAYS), session: AsyncSession = Depends(get_session)):
    """Funnel and retention per signup-day cohort, derived from case activity (docs/operations.md «Funnel and retention»).
    Cached 60 s per worker; a failing section comes back as {"error": "section_failed"} while the rest stays intact."""
    hit = _funnel_cache.get_sync(days)
    if hit is not None:
        return hit
    out = await funnel_service.build(session, days)
    if not any(isinstance(v, dict) and v.get("error") for v in out.values()):  # never cache a partial answer
        _funnel_cache.put_sync(days, out)
    return out


_economy_cache = TTLCache("admin_economy", ttl=60, max_size=8)


@router.get("/economy")
async def economy_report(days: int = Query(14, ge=1, le=economy_service.MAX_DAYS), session: AsyncSession = Depends(get_session)):
    """Coin economy health: flows, balances, hints and tools, what happens after a loss (docs/operations.md «Economy health»).
    Cached 60 s per worker; a failing section comes back as {"error": "section_failed"}."""
    hit = _economy_cache.get_sync(days)
    if hit is not None:
        return hit
    out = await economy_service.build(session, days)
    if not any(isinstance(v, dict) and v.get("error") for v in out.values()):
        _economy_cache.put_sync(days, out)
    return out


class ClearLockIn(BaseModel):
    id: str = Field(min_length=4, max_length=32, pattern=r"^[0-9a-f]+$")


@router.post("/rate-limit/clear")
async def clear_lockout(body: ClearLockIn, session: AsyncSession = Depends(get_session)):
    """Lift one admin lockout (the id is shown on the Health screen); recorded in the admin log."""
    existed = await limiter.clear_lockout(body.id)
    session.add(AdminLog(action="rl_clear", target=body.id[:12], detail={"existed": existed}))
    await session.commit()
    return {"cleared": existed}


@router.get("/health2")
async def health2(session: AsyncSession = Depends(get_session)):
    """The Health screen: server, both addresses, content, players, security. Never fails as a whole."""
    return await health_service.build(session)


@router.get("/liara")
async def liara(refresh: bool = False):
    """Liara wallet balance (the token stays on the server; cached 5 min, one real call per 30 s)."""
    return await health_service.liara_balance(refresh)


@router.get("/log")
async def log(limit: int = Query(100, ge=1, le=300), session: AsyncSession = Depends(get_session)):
    rows = (await session.execute(select(AdminLog).order_by(AdminLog.id.desc()).limit(limit))).scalars().all()
    return [{"t": ts(r.at), "action": r.action, "target": r.target, "detail": r.detail} for r in rows]


class SmsTestIn(BaseModel):
    phone: str = Field(min_length=10, max_length=20)


@router.post("/sms-test")
async def sms_test(body: SmsTestIn):
    """Sends one real code SMS to this number (nothing is stored) so the operator can check Ghasedak."""
    from ..services import sms
    from ..services.ratelimit import enforce
    phone = sms.normalize_phone(body.phone)
    if phone is None:
        return {"ok": False, "error": "bad_phone", "detail": "شماره باید موبایل ایران باشد (مثل 0912...)"}
    await enforce("sms_phone", sms.phone_hash(phone))
    await enforce("sms_daily", "all")
    try:
        await sms.send_code(phone, sms.new_code())
    except sms.SmsError as e:
        return {"ok": False, "error": e.code, "detail": e.detail or ("حالت: " + get_settings().sms_mode)}
    return {"ok": True, "mode": get_settings().sms_mode,
            "detail": "ارسال شد" if get_settings().sms_mode == "ghasedak" else "حالت fake است: پیامک واقعی نمی‌رود"}


class LinkPhoneIn(BaseModel):
    phone: str = Field(min_length=10, max_length=20)
    take_over: bool = False  # the number is on another account: take it from there (that account stays, as a guest)


@router.post("/players/{player_id}/phone")
async def link_phone(player_id: str, body: LinkPhoneIn, session: AsyncSession = Depends(get_session)):
    """Support: attach (or replace) the phone number of an account, so its owner can sign in with that number.
    Nothing is sent and no coins are paid. The log keeps only the last 4 digits."""
    from ..services import sms
    p = await session.get(Player, player_id)
    if p is None:
        raise HTTPException(404, "no_player")
    phone = sms.normalize_phone(body.phone)
    if phone is None:
        raise HTTPException(422, "bad_phone")
    phash = sms.phone_hash(phone)
    other = await session.scalar(select(Player.id).where(Player.phone_hash == phash))
    released = None
    if other is not None and other != p.id:
        if not body.take_over:
            raise HTTPException(409, "phone_taken")
        old = await session.get(Player, other)
        old.phone_hash = None
        old.phone_last4 = None
        old.phone_verified_at = None
        await session.flush()  # free the unique number before it is used again
        released = {"id": old.id, "nickname": old.nickname}
        session.add(AdminLog(action="release_phone", target=old.id, detail={"last4": phone[-4:], "to": p.id}))
    p.phone_hash = phash
    p.phone_last4 = phone[-4:]
    p.phone_verified_at = datetime.now(timezone.utc).replace(tzinfo=None)
    session.add(AdminLog(action="link_phone", target=p.id, detail={"last4": phone[-4:]}))
    await session.commit()
    return {"ok": True, "phone_last4": phone[-4:], "released_from": released}


class CaseResetIn(BaseModel):
    case_id: str = Field(min_length=1, max_length=16)
    confirm: bool = False


def _reset_error(e: "case_reset.ResetError") -> HTTPException:
    return HTTPException(e.status, e.code)


@router.get("/players/{player_id}/case-reset")
async def case_reset_preview(player_id: str, case_id: str = Query(..., min_length=1, max_length=16),
                             session: AsyncSession = Depends(get_session)):
    """READ ONLY. What «ریست پرونده» would clear for this player and case."""
    try:
        out = await case_reset.preview(session, player_id, case_id)
    except case_reset.ResetError as e:
        raise _reset_error(e)
    return {**out, "title": _title(case_id)}


@router.post("/players/{player_id}/case-reset")
async def case_reset_apply(player_id: str, body: CaseResetIn, session: AsyncSession = Depends(get_session)):
    """Support: put one case back to «not played» for one player (see services/case_reset.py). Needs confirm=true."""
    if not body.confirm:
        raise HTTPException(422, "confirm_needed")
    from ..services.ratelimit import enforce
    await enforce("admin_case_reset", "all")
    try:
        return await case_reset.apply(session, player_id, body.case_id)
    except case_reset.ResetError as e:
        raise _reset_error(e)


class ReviewReplyIn(BaseModel):
    text: str = Field(min_length=1, max_length=2000)


@router.get("/bazaar-reviews")
async def bazaar_reviews_list(unreplied: bool = False, max_rate: int | None = Query(None, ge=1, le=5),
                              cursor: str | None = Query(None, max_length=300)):
    """The latest Cafe Bazaar reviews (read from Bazaar, cached a minute). A Bazaar problem is a normal answer
    {"ok": false, "error", "detail"}, never an error page, so the rest of the panel keeps working."""
    try:
        data = await bazaar_reviews.list_reviews(get_settings(), only_unreplied=unreplied, max_rate=max_rate, cursor=cursor)
    except bazaar_reviews.ReviewsError as e:
        return {"ok": False, "error": e.code, "detail": e.message}
    return {"ok": True, **data}


@router.post("/bazaar-reviews/{review_id}/reply")
async def bazaar_reviews_reply(review_id: int, body: ReviewReplyIn):
    from ..services.ratelimit import enforce
    await enforce("admin_reply", "all")
    try:
        await bazaar_reviews.reply(get_settings(), review_id, body.text)
    except bazaar_reviews.ReviewsError as e:
        return {"ok": False, "error": e.code, "detail": e.message}
    return {"ok": True, "detail": "پاسخ فرستاده شد؛ بعد از تأیید بازار دیده می‌شود"}


# ---- «شکار سه‌روزه» (app/hunt.py): on/off, start, speed, testers, live numbers -------------------------------------
class HuntIn(BaseModel):
    audience: str = Field(pattern="^(off|testers|all)$")
    start: str | None = Field(default=None, max_length=20)   # "now", unix seconds as text, or empty = not scheduled
    speed: int = Field(default=1, ge=1, le=120)


class TesterIdIn(BaseModel):
    tester: bool = True


@router.get("/hunt")
async def hunt_view(session: AsyncSession = Depends(get_session)):
    """READ ONLY. The hunt settings and its live numbers (testers' rows included: this is the owner's test)."""
    from .. import hunt
    from ..models import HuntState
    from ..services.remote_config import load_config
    from .hunt import collective
    cfg = hunt.config(await load_config(session))
    h = hunt.load(cfg["id"]) or {}
    rows = (await session.execute(select(HuntState.accused, HuntState.solved, HuntState.holds, HuntState.early)
                                  .where(HuntState.hunt_id == cfg["id"]).limit(5000))).all()
    by = defaultdict(int)
    holds = early = 0
    for acc, _solved, hd, ea in rows:
        if acc:
            by[acc] += 1
        holds += sum((hd or {}).values())
        early += len(ea or [])
    spent = await session.scalar(select(func.coalesce(func.sum(-CoinLog.amount), 0)).where(
        CoinLog.reason.in_(("hunt_hold", "hunt_early")))) or 0
    names = {s["id"]: s["name"] for s in h.get("suspects", [])}
    testers = (await session.execute(select(Player.id, Player.nickname).where(Player.tester.is_(True)).limit(50))).all()
    out = {"config": cfg, "title": h.get("title"), "duration_hours": round(h.get("duration_minutes", 0) / 60, 1),
           "stats": await collective(session, cfg["id"]) | {"holds": holds, "early": early, "coins_spent": int(spent),
                    "accused": [{"suspect": names.get(k, k), "n": v, "culprit": k == h.get("answer", {}).get("culprit")} for k, v in sorted(by.items(), key=lambda x: -x[1])]},
           "testers": [{"id": i, "nickname": n} for i, n in testers]}
    if cfg["starts_at"]:
        out["ends_at"] = hunt.wall(cfg, int(h.get("duration_minutes", 0)))
    return out


@router.post("/hunt")
async def hunt_set(body: HuntIn, session: AsyncSession = Depends(get_session)):
    from .. import gameclock
    from ..models import ConfigValue
    from ..services.remote_config import invalidate
    start = None
    if body.start == "now":
        start = int(gameclock.now().timestamp())
    elif body.start:
        try:
            start = int(body.start)
        except ValueError:
            raise HTTPException(422, "bad_start")
    value = {"id": "h001", "audience": body.audience, "starts_at": start, "speed": body.speed}
    row = await session.get(ConfigValue, "hunt")
    if row is None:
        session.add(ConfigValue(key="hunt", value=value))
    else:
        row.value = value
    session.add(AdminLog(action="hunt", target="h001", detail=value))
    await session.commit()
    invalidate()
    return await hunt_view(session)


@router.post("/hunt/reset")
async def hunt_reset(session: AsyncSession = Depends(get_session)):
    """Clears every player's game of the current hunt, for another test run. Refused while it is open to everybody."""
    from sqlalchemy import delete
    from .. import hunt
    from ..models import HuntState
    from ..services.remote_config import load_config
    cfg = hunt.config(await load_config(session))
    if cfg["audience"] == "all":
        raise HTTPException(409, "hunt_is_public")
    await session.execute(delete(HuntState).where(HuntState.hunt_id == cfg["id"]))
    session.add(AdminLog(action="hunt_reset", target=cfg["id"], detail={}))
    await session.commit()
    return await hunt_view(session)


@router.post("/players/{player_id}/tester")
async def player_tester(player_id: str, body: TesterIdIn, session: AsyncSession = Depends(get_session)):
    p = await session.get(Player, player_id)
    if p is None:
        raise HTTPException(404, "no_player")
    p.tester = body.tester
    session.add(AdminLog(action="tester" if body.tester else "untester", target=p.id, detail={"nickname": p.nickname}))
    await session.commit()
    return {"id": p.id, "tester": p.tester}


# ---- «کی کجا؟» (app/kikoja.py): who sees it, live numbers, reset for another test ---------------------------------
class KikojaIn(BaseModel):
    audience: str = Field(pattern="^(off|testers|all)$")


@router.get("/kikoja")
async def kikoja_view(session: AsyncSession = Depends(get_session)):
    """READ ONLY. The game's setting and its numbers (testers' rows included: this is the owner's test)."""
    from .. import kikoja
    from ..models import KikojaRun
    from ..services.remote_config import load_config
    cfg = kikoja.config(await load_config(session))
    runs = await session.scalar(select(func.count(KikojaRun.id))) or 0
    solved = await session.scalar(select(func.count(KikojaRun.id)).where(KikojaRun.solved.is_(True))) or 0
    failed = await session.scalar(select(func.count(KikojaRun.id)).where(
        KikojaRun.solved.is_(False), KikojaRun.mistakes >= kikoja.MAX_MISTAKES)) or 0
    stars = await session.scalar(select(func.coalesce(func.avg(KikojaRun.stars), 0)).where(KikojaRun.solved.is_(True))) or 0
    paid = await session.scalar(select(func.coalesce(func.sum(KikojaRun.reward), 0))) or 0
    spent = await session.scalar(select(func.coalesce(func.sum(-CoinLog.amount), 0)).where(
        CoinLog.reason.in_(("kikoja_hint", "kikoja_reopen", "kikoja_unlock")))) or 0
    unlock_coins = await session.scalar(select(func.coalesce(func.sum(-CoinLog.amount), 0)).where(CoinLog.reason == "kikoja_unlock")) or 0
    by_level = {}
    for lv in kikoja.LEVELS:
        like = f"{(kikoja.level_pool(lv) or [{'id': 'x'}])[0]['id'][0]}%"
        n_runs = await session.scalar(select(func.count(KikojaRun.id)).where(KikojaRun.puzzle_id.like(like))) or 0
        n_solved = await session.scalar(select(func.count(KikojaRun.id)).where(KikojaRun.puzzle_id.like(like), KikojaRun.solved.is_(True))) or 0
        n_paid = await session.scalar(select(func.count(KikojaRun.id)).where(KikojaRun.puzzle_id.like(like), KikojaRun.unlocked.is_(True))) or 0
        by_level[lv] = {"runs": n_runs, "solved": n_solved, "unlocked": n_paid, "puzzles": len(kikoja.level_pool(lv)),
                        "today": (kikoja.puzzle(lv, 0, cfg) or {}).get("id")}
    today = kikoja.puzzle("easy", 0, cfg) or {}
    testers = (await session.execute(select(Player.id, Player.nickname).where(Player.tester.is_(True)).limit(50))).all()
    return {"config": cfg, "day_number": kikoja.day_number(cfg), "days_left": kikoja.days_left(cfg), "first_day": kikoja.first_day(cfg).isoformat(), "puzzles": len(kikoja.pool()), "today": today.get("id"),
            "stats": {"runs": runs, "solved": solved, "failed": failed, "avg_stars": round(float(stars), 2),
                      "coins_paid": int(paid), "coins_spent": int(spent), "coins_unlock": int(unlock_coins), "by_level": by_level},
            "testers": [{"id": i, "nickname": n} for i, n in testers]}


def kikoja_cfg(raw) -> dict:
    from .. import kikoja
    return kikoja.config({"kikoja": raw if isinstance(raw, dict) else {}})


@router.get("/kikoja/report")
async def kikoja_report(days: int = Query(7, ge=1, le=60), testers: bool = True, session: AsyncSession = Depends(get_session)):
    """READ ONLY. Funnel, wrong steps, hints, retention and every puzzle of the last `days` days (app/kikoja_log.py)."""
    from .. import kikoja_log
    return await kikoja_log.report(session, days, testers)


@router.get("/kikoja/log")
async def kikoja_log_view(limit: int = Query(100, ge=1, le=300), player: str = Query("", max_length=32), level: str = Query("", pattern="^(easy|medium|hard)?$"),
                          puzzle: str = Query("", max_length=8), name: str = Query("", max_length=16), before_id: int = Query(0, ge=0),
                          session: AsyncSession = Depends(get_session)):
    """READ ONLY. The detectives' steps, newest first, like the case log (filter by player id prefix, level, puzzle or kind of step)."""
    from .. import kikoja_log
    return {"items": await kikoja_log.timeline(session, limit, player, level, puzzle, name, before_id)}


@router.post("/kikoja")
async def kikoja_set(body: KikojaIn, session: AsyncSession = Depends(get_session)):
    from ..models import ConfigValue
    from ..services.remote_config import invalidate
    row = await session.get(ConfigValue, "kikoja")
    keep = kikoja_cfg(row.value if row else {})   # the start day survives a change of audience
    value = {"audience": body.audience, "start": keep["start"]}
    if row is None:
        session.add(ConfigValue(key="kikoja", value=value))
    else:
        row.value = value
    session.add(AdminLog(action="kikoja", target="kikoja", detail=value))
    await session.commit()
    invalidate()
    return await kikoja_view(session)


@router.post("/kikoja/start")
async def kikoja_start(session: AsyncSession = Depends(get_session)):
    """«شروع از همین الان»: today's puzzles become puzzle #1 and the game restarts for the testers (their runs are cleared).
    Refused while the game is open to everybody, like the reset."""
    from sqlalchemy import delete
    from .. import kikoja
    from ..models import ConfigValue, KikojaRun
    from ..services.remote_config import invalidate, load_config
    cfg = kikoja.config(await load_config(session))
    if cfg["audience"] == "all":
        raise HTTPException(409, "kikoja_is_public")
    value = {"audience": cfg["audience"], "start": kikoja.day().isoformat()}
    row = await session.get(ConfigValue, "kikoja")
    if row is None:
        session.add(ConfigValue(key="kikoja", value=value))
    else:
        row.value = value
    await session.execute(delete(KikojaRun))
    session.add(AdminLog(action="kikoja_start", target="kikoja", detail=value))
    await session.commit()
    invalidate()
    return await kikoja_view(session)


@router.post("/kikoja/reset")
async def kikoja_reset(session: AsyncSession = Depends(get_session)):
    """Clears every player's runs, for another test. Refused while the game is open to everybody."""
    from sqlalchemy import delete
    from .. import kikoja
    from ..models import KikojaRun
    from ..services.remote_config import load_config
    if kikoja.config(await load_config(session))["audience"] == "all":
        raise HTTPException(409, "kikoja_is_public")
    await session.execute(delete(KikojaRun))
    session.add(AdminLog(action="kikoja_reset", target="kikoja", detail={}))
    await session.commit()
    return await kikoja_view(session)
