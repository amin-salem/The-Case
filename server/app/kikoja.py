"""«کی کجا؟» — the small deduction game (Amin, 25 Nov 2026). Rules live here; the page that plays it is shipped with the app
(app/assets/kikoja/index.html) and never knows an answer: the pool of verified puzzles stays on the server and everything
that earns something (coins, stars, the accusation) is decided here, once, under the player's row lock.

A puzzle (content/kikoja/puzzles.json, made and verified by tools/kikoja/generate.js) has a public part (house, statements,
locks, cast) and `answer` (thief, the one false statement, real paths, every accepted proof, hints). The answer reaches a
phone only after the player solved the puzzle."""
from __future__ import annotations

import json
from functools import lru_cache
from pathlib import Path

from datetime import date, datetime, timedelta

from . import gameclock

POOL = Path(__file__).resolve().parent / "content" / "kikoja" / "puzzles.json"
AUDIENCES = ("off", "testers", "all")
DEFAULT_CONFIG = {"audience": "off", "start": None}   # start: the day (ISO date) puzzle #1 opened; None = the old rule (the pool turns with the calendar)
LEVELS = ("easy", "medium", "hard")
OPEN_HOUR = 9               # the three puzzles change every day at 09:00 Tehran (the main case still opens at 21:00)
UNLOCK = {"easy": 0, "medium": 30, "hard": 50}   # coins to open a level for today; easy is free (Amin, 25 Nov 2026)
PRICES = {"time": 15, "pair": 35, "reopen": 15}
REWARD = 5                  # coins, only for the FREE level solved cleanly (3 stars) the first time: a paid level never pays coins
REWARD_LEVELS = ("easy",)
MAX_MISTAKES = 3
ARCHIVE_DAYS = 7            # past days the archive shows (Amin, 25 Nov 2026: 7 while testing, more later). Must stay at most pool size - 3 so no archived puzzle is today's
MAX_SECS = 6 * 3600


@lru_cache(maxsize=1)
def pool() -> list[dict]:
    try:
        return json.loads(POOL.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []


def config(cfg: dict) -> dict:
    raw = cfg.get("kikoja") if isinstance(cfg.get("kikoja"), dict) else {}
    out = dict(DEFAULT_CONFIG) | {k: raw[k] for k in DEFAULT_CONFIG if k in raw}
    if out["audience"] not in AUDIENCES:
        out["audience"] = "off"
    try:
        out["start"] = date.fromisoformat(out["start"]).isoformat() if out["start"] else None
    except (TypeError, ValueError):
        out["start"] = None
    return out


def visible(cfg: dict, player) -> bool:
    if cfg["audience"] == "all":
        return True
    return cfg["audience"] == "testers" and bool(getattr(player, "tester", False))


def mission_open(cfg: dict, player, mission_day: str) -> bool:
    """May the daily missions of this day ask this player to solve a puzzle? Only when the game is shown to him and has one that day."""
    return visible(cfg, player) and puzzle_on("easy", date.fromisoformat(mission_day), first_day(cfg)) is not None


def day(dt: datetime | None = None) -> date:
    """The «کی کجا؟» day a moment belongs to: it starts at 09:00 Tehran (named by the date it starts on)."""
    loc = gameclock._local(dt)
    return loc.date() if loc.hour >= OPEN_HOUR else loc.date() - timedelta(days=1)


def next_open(dt: datetime | None = None) -> datetime:
    """When the next set of puzzles opens (aware, Tehran)."""
    d = day(dt) + timedelta(days=1)
    return datetime(d.year, d.month, d.day, OPEN_HOUR, tzinfo=gameclock.tz())


def level_pool(level: str) -> list[dict]:
    return [p for p in pool() if p.get("level") == level]


# The first day of the game (puzzle #1 of every level opened on this day). From then on day n is ALWAYS pool[n-1]: the puzzle of a calendar
# day never depends on how many puzzles exist, on a deploy or on a restart (28-29 Nov 2026: the old «date mod pool size» rule moved every
# day's puzzle when the pool grew from 10 to 17). New puzzles are only ever APPENDED to the pool; a day with no puzzle yet has none (the
# card stays hidden) instead of repeating an old one, so a day never changes after it was shown. The owner's «شروع از همین الان» in the
# admin panel (config `kikoja.start`) moves the first day, and only before the game is open to everybody.
FIRST_DAY = date(2026, 11, 29)


def first_day(cfg: dict | None = None) -> date:
    start = (cfg or {}).get("start")
    return date.fromisoformat(start) if start else FIRST_DAY


def puzzle_on(level: str, d: date, first: date = FIRST_DAY) -> dict | None:
    """The puzzle of a level on calendar day `d`: pool[(d - first)], or None before the first day / after the last puzzle."""
    n = (d - first).days
    p = level_pool(level)
    return p[n] if p and 0 <= n < len(p) else None


def today_puzzle(level: str = "easy", back: int = 0) -> dict | None:
    """The level's puzzle of today (back=0) or of `back` days ago, under the built-in first day."""
    return puzzle_on(level, day() - timedelta(days=back), FIRST_DAY)


def puzzle(level: str, back: int, cfg: dict) -> dict | None:
    """The puzzle of a level `back` days ago under the admin's setting (a start day moves the first day)."""
    if not cfg.get("start"):
        return today_puzzle(level, back)
    return puzzle_on(level, day() - timedelta(days=back), first_day(cfg))


def archive_days(cfg: dict) -> int:
    """How many past days the archive may show: at most ARCHIVE_DAYS, and never a day before the first day."""
    return max(0, min(ARCHIVE_DAYS, (day() - first_day(cfg)).days))


def day_number(cfg: dict) -> int:
    """«روز N» of the game since the first day (1 on the first day)."""
    return (day() - first_day(cfg)).days + 1


def days_left(cfg: dict) -> int:
    """How many days AFTER today still have a puzzle in every level (negative: today has none in some level). The panel warns when low."""
    return min(len(level_pool(lv)) for lv in LEVELS) - day_number(cfg)


def price_of(level: str) -> int:
    return int(UNLOCK.get(level, 0))


def by_id(pid: str) -> dict | None:
    return next((x for x in pool() if x["id"] == pid), None)


# The movement rule, told to the detective inside the story paragraph (Amin, 1 Dec 2026). The page already shows `story`, so no app build is needed.
RULE_NOTE = "هر ساعت ۱۵ دقیقه‌ست و هر کس تو ۱۵ دقیقه فقط می‌تونه از یه در رد بشه؛ پس از یه اتاق فقط به اتاقِ کناریش می‌رسه."
LOCK_NOTE = "درِ قفل‌شده هم تو اون ساعت رد شدنی نیست."


def public(p: dict) -> dict:
    """What a phone may see before the puzzle is solved: everything except `answer`."""
    out = {k: v for k, v in p.items() if k != "answer"}
    out["story"] = f"{p['story']} {RULE_NOTE}" + (f" {LOCK_NOTE}" if p.get("locks") else "")
    return out


def reveal(p: dict, proof: list | None) -> dict:
    a = p["answer"]
    return {"thief": a["thief"], "lie": a["lie"], "paths": a["paths"], "proof": proof or []}


def hint_data(p: dict, kinds: list[str]) -> dict:
    h = p["answer"]["hints"]
    return {k: h[k] for k in kinds if k in h}


def judge(p: dict, who: int, lie: str, con: str, wit: list[str]) -> str | None:
    """None = a complete proof; else the step the player goes back to: who | lie | con | wit."""
    a = p["answer"]
    if who != a["thief"]:
        return "who"
    if lie != a["lie"]:
        return "lie"
    wits = a["cons"].get(con)
    if wits is None:
        return "con"
    if not wits:                       # a fact, or the rule alone clears the other speaker: no witness needed
        return None
    ids = sorted(set(wit))
    if len(ids) > 2 or not any(sorted(w) == ids for w in wits):
        return "wit"
    return None


def stars_for(mistakes: int, hints: list, reopened: bool) -> int:
    if reopened:
        return 1
    return max(1, 3 - mistakes - (1 if hints else 0))
