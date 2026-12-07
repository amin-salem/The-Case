"""«کی کجا؟» activity log and report (Amin, 29 Nov 2026): every step a detective takes is one row in the existing `events` table (no new
table, no migration), written by the server itself so a player can neither skip nor fake it. The admin panel reads them as a timeline
(like the case log) and as numbers: funnel, where the accusations go wrong, hints, retention, every puzzle.

Fail open: a broken log must never break the game, so every write here swallows its own errors."""
from __future__ import annotations

import logging
from collections import Counter, defaultdict
from datetime import datetime, timedelta, timezone
from statistics import median

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from .cache import TTLCache
from .models import CoinLog, Event, KikojaRun, Player, utcnow

log = logging.getLogger("kikoja")

NAMES = ("kj_card", "kj_view", "kj_unlock", "kj_hint", "kj_wrong", "kj_solve", "kj_fail", "kj_reopen", "kj_guide", "kj_find")
_ROW_CAP = 40000                              # one report never reads more rows than this
_seen = TTLCache("kikoja_log_seen", ttl=600, max_size=5000)   # per worker: a reload or a home refresh is not a new «view»
STEP_FA = {"who": "دزد", "lie": "دروغ", "con": "تناقض", "wit": "شاهد"}
LEVEL_FA = {"easy": "آسان", "medium": "متوسط", "hard": "سخت"}


def record(session: AsyncSession, player_id: str, name: str, **props) -> None:
    """Adds one event to the caller's transaction (it commits with the action itself)."""
    try:
        session.add(Event(player_id=player_id, name=name, props={k: v for k, v in props.items() if v is not None}, ts=utcnow()))
    except Exception:                                                  # pragma: no cover - fail open
        log.warning("kikoja log failed name=%s", name)


def first_time(key: tuple) -> bool:
    """True once per worker per 10 minutes for this key (card and view events are throttled so a flood of reloads cannot fill the table)."""
    if _seen.get_sync(key):
        return False
    _seen.put_sync(key, True)
    return True


async def commit_quietly(session: AsyncSession) -> None:
    try:
        await session.commit()
    except Exception:                                                  # pragma: no cover - fail open
        await session.rollback()
        log.warning("kikoja log commit failed")


def _day(t: datetime) -> str:
    """The game day (it turns at 09:00 Tehran) a stored UTC moment belongs to."""
    from . import gameclock, kikoja
    loc = gameclock._local(t)
    return (loc.date() if loc.hour >= kikoja.OPEN_HOUR else loc.date() - timedelta(days=1)).isoformat()


def label(name: str, p: dict) -> str:
    lv = LEVEL_FA.get(p.get("level"), p.get("level") or "")
    where = f"{lv} · {p.get('puzzle', '')}" + (f" · {p['back']} روز قبل" if p.get("back") else "")
    if name == "kj_card":
        return "کارت کی کجا؟ را در خانه دید"
    if name == "kj_view":
        return f"{where} را باز کرد" + (" (قفل)" if p.get("open") is False else "")
    if name == "kj_unlock":
        return f"{where} را با {p.get('price', 0)} سکه باز کرد"
    if name == "kj_hint":
        return f"{where}: راهنمای «{'ساعتِ مهم' if p.get('kind') == 'time' else 'دو مظنون'}» خرید"
    if name == "kj_wrong":
        return f"{where}: اتهام اشتباه در قسمت «{STEP_FA.get(p.get('step'), p.get('step'))}» (" + ("رایگان" if p.get("free") else f"اشتباه {p.get('mistakes')}") + ")"
    if name == "kj_solve":
        return f"{where}: حل کرد · {p.get('stars')}★ · {p.get('secs')} ثانیه · {p.get('mistakes')} اشتباه · {p.get('hints', 0)} راهنما" + (f" · {p['paid']} سکه جایزه" if p.get("paid") else "") + (f" · {p['xp']} تجربه" if p.get("xp") else "")
    if name == "kj_fail":
        return f"{where}: سه اشتباه، بسته شد"
    if name == "kj_reopen":
        return f"{where}: دوباره باز کرد" + (" (رایگان)" if p.get("price") == 0 else "")
    if name == "kj_guide":
        return f"{where}: راهنمای بار اول را دید"
    if name == "kj_find":
        return f"{where}: لحظه‌ی کشف (دو حرفِ ناجور)"
    return name


async def timeline(session: AsyncSession, limit: int = 100, player: str = "", level: str = "", puzzle: str = "", name: str = "", before_id: int = 0) -> list[dict]:
    q = select(Event).where(Event.name.in_(NAMES))
    if player:
        q = q.where(Event.player_id.like(player[:32] + "%"))
    if name in NAMES:
        q = q.where(Event.name == name)
    if before_id:
        q = q.where(Event.id < before_id)
    # level / puzzle live inside the JSON props: filtered in Python on a bounded window so it works on SQLite and PostgreSQL alike
    rows = (await session.execute(q.order_by(Event.id.desc()).limit(min(max(limit, 1), 300) * (6 if (level or puzzle) else 1)))).scalars().all()
    out = []
    for e in rows:
        p = e.props or {}
        if level and p.get("level") != level or puzzle and p.get("puzzle") != puzzle:
            continue
        out.append({"id": e.id, "t": int(e.ts.replace(tzinfo=timezone.utc).timestamp()), "pid": e.player_id, "name": e.name, "level": p.get("level"),
                    "puzzle": p.get("puzzle"), "text": label(e.name, p), "after": p.get("t")})
        if len(out) >= limit:
            break
    nick = dict((await session.execute(select(Player.id, Player.nickname).where(Player.id.in_({o["pid"] for o in out})))).all()) if out else {}
    for o in out:
        o["nick"] = nick.get(o["pid"], "")
    return out


def gameclock_now() -> datetime:
    from . import gameclock
    return gameclock.now().astimezone(timezone.utc).replace(tzinfo=None)


def _pct(a: int, b: int) -> float | None:
    return round(100 * a / b, 1) if b else None


async def report(session: AsyncSession, days: int = 7, testers: bool = True) -> dict:
    days = min(max(days, 1), 60)
    now = gameclock_now()
    since = now - timedelta(days=days)
    tester_ids = set() if testers else set((await session.scalars(select(Player.id).where(Player.tester.is_(True)))).all())
    rows = (await session.execute(select(Event.player_id, Event.name, Event.props, Event.ts).where(Event.name.in_(NAMES), Event.ts >= since - timedelta(days=8))
                                  .order_by(Event.id.desc()).limit(_ROW_CAP))).all()
    rows = [r for r in rows if r[0] not in tester_ids]
    first = {pid: t for pid, t in (await session.execute(select(Event.player_id, func.min(Event.ts)).where(Event.name.in_(NAMES)).group_by(Event.player_id))).all()
             if pid not in tester_ids}
    inwin = [r for r in rows if r[3] >= since]
    # funnel, per level, counted in distinct detectives
    seen_card = {r[0] for r in inwin if r[1] == "kj_card"}
    lv: dict[str, dict[str, set]] = {l: defaultdict(set) for l in LEVEL_FA}
    wrong, hints, secs, stars = {l: Counter() for l in LEVEL_FA}, {l: Counter() for l in LEVEL_FA}, {l: [] for l in LEVEL_FA}, {l: Counter() for l in LEVEL_FA}
    for pid, name, p, _ in inwin:
        p, l = p or {}, (p or {}).get("level")
        if l not in lv:
            continue
        lv[l][name].add(pid)
        if name == "kj_wrong":
            wrong[l][p.get("step")] += 1
        elif name == "kj_hint":
            hints[l][p.get("kind")] += 1
        elif name == "kj_solve":
            secs[l].append(int(p.get("secs") or 0))
            stars[l][int(p.get("stars") or 0)] += 1
    funnel = {}
    for l in LEVEL_FA:
        v, played = lv[l], lv[l]["kj_wrong"] | lv[l]["kj_solve"] | lv[l]["kj_hint"] | lv[l]["kj_unlock"]
        funnel[l] = {"guide": len(v["kj_guide"]), "found": len(v["kj_find"]), "viewed": len(v["kj_view"]), "unlocked": len(v["kj_unlock"]), "played": len(played), "solved": len(v["kj_solve"]),
                     "failed": len(v["kj_fail"]), "reopened": len(v["kj_reopen"]), "viewed_to_played": _pct(len(played), len(v["kj_view"])),
                     "played_to_solved": _pct(len(v["kj_solve"]), len(played)), "wrong": dict(wrong[l]), "hints": dict(hints[l]),
                     "stars": {str(k): n for k, n in sorted(stars[l].items())}, "median_secs": int(median(secs[l])) if secs[l] else None}
    # days: who played, and the retention of the people who started on a day (d1 / d3 / d7 = came back exactly that many days later)
    active: dict[str, set] = defaultdict(set)
    for pid, name, _, t in rows:
        if name != "kj_card":
            active[_day(t)].add(pid)
    cohorts: dict[str, set] = defaultdict(set)
    for pid, t in first.items():
        if t >= since:
            cohorts[_day(t)].add(pid)
    today = _day(gameclock_now())
    daily = []
    for d in sorted(set(active) | set(cohorts)):
        if d < _day(since):
            continue
        row = {"day": d, "active": len(active.get(d, ())), "new": len(cohorts.get(d, ()))}
        for n in (1, 3, 7):
            due = (datetime.fromisoformat(d) + timedelta(days=n)).date().isoformat()
            row[f"d{n}"] = _pct(len(cohorts.get(d, set()) & active.get(due, set())), len(cohorts.get(d, ()))) if due <= today and cohorts.get(d) else None
        daily.append(row)
    # puzzles: one row per puzzle that somebody opened in the window
    runs = (await session.execute(select(KikojaRun.player_id, KikojaRun.puzzle_id, KikojaRun.mistakes, KikojaRun.hints, KikojaRun.solved, KikojaRun.stars,
                                         KikojaRun.secs).where(KikojaRun.created_at >= since))).all()
    per: dict[str, list] = defaultdict(list)
    for r in runs:
        if r[0] not in tester_ids:
            per[r[1]].append(r)
    puzzles = [{"id": pid, "players": len(rs), "solved": sum(1 for r in rs if r[4]), "solved_pct": _pct(sum(1 for r in rs if r[4]), len(rs)),
                "three_stars_pct": _pct(sum(1 for r in rs if r[4] and r[5] == 3), len(rs)), "avg_mistakes": round(sum(r[2] for r in rs) / len(rs), 2),
                "hint_pct": _pct(sum(1 for r in rs if r[3]), len(rs)),
                "median_secs": int(median([r[6] for r in rs if r[4] and r[6]])) if any(r[4] and r[6] for r in rs) else None}
               for pid, rs in sorted(per.items())]
    coins = {}
    for reason, total, n in (await session.execute(select(CoinLog.reason, func.sum(CoinLog.amount), func.count()).where(
            CoinLog.at >= since, CoinLog.reason.like("kikoja_%")).group_by(CoinLog.reason))).all():
        coins[reason] = {"sum": int(total or 0), "n": int(n)}
    return {"days": days, "testers": testers, "since": since.isoformat(), "card_players": len(seen_card), "players": len({r[0] for r in inwin if r[1] != "kj_card"}),
            "funnel": funnel, "daily": daily, "puzzles": puzzles, "coins": coins, "rows": len(rows), "capped": len(rows) >= _ROW_CAP}
