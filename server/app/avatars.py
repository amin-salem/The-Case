"""Profile avatars and frames (docs/avatars-plan.md). The server is the boss of what a player owns.

Three ways to get one: free (everyone), a goal (unlocked by itself, kept forever) or the coin shop (bought once).
Goals watch a number about the player, like achievements do. Prices live in economy.py.
"""
from __future__ import annotations

from dataclasses import dataclass
from datetime import date, timedelta

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from sqlalchemy.ext.asyncio import AsyncSession

from . import economy as eco
from .models import Player, PlayerAvatar, StoryProgress

FREE_AVATARS = 10                # det_01 .. det_10 (the images shipped with the app)
DEFAULT_FRAME = "frame_brass"


@dataclass(frozen=True)
class Item:
    id: str
    kind: str                    # avatar | frame
    title: str
    story: str
    how: str                     # free | goal | shop
    rarity: str = "common"       # common | rare | epic | legendary
    metric: str = ""             # for goals
    target: int = 0
    goal: str = ""               # the goal in words
    price: int = 0


def _free() -> list[Item]:
    return [Item(f"det_{i:02d}", "avatar", f"کارآگاه {i}", "", "free") for i in range(1, FREE_AVATARS + 1)]


AVATARS: list[Item] = _free() + [
    Item("ex_rookie", "avatar", "کارآگاه تازه‌نفس", "اولین نشانش را تازه گرفته و هنوز بوی تازگی می‌دهد.", "goal", "rare",
         "cases_solved", 10, "۱۰ پرونده حل کن"),
    Item("ex_nightowl", "avatar", "شب‌زنده‌دار", "چراغش تا صبح روشن است و باران هم خسته‌اش نمی‌کند.", "goal", "rare",
         "best_streak", 7, "۷ شب پشت سر هم پرونده‌ی روز را حل کن"),
    Item("ex_ironstreak", "avatar", "زنجیره‌ی آهنین", "حلقه به حلقه، شب به شب؛ زنجیرش هیچ‌وقت پاره نمی‌شود.", "goal", "epic",
         "best_streak", 30, "۳۰ شب پشت سر هم پرونده‌ی روز را حل کن"),
    Item("ex_threestar", "avatar", "سه‌پلاکِ واقعی", "روی سینه‌اش سه پلاک، و هر کدام را با دقت گرفته.", "goal", "epic",
         "case_3stars", 25, "۲۵ پرونده را با ۳ پلاک حل کن"),
    Item("ex_nohint", "avatar", "چشم‌تیز", "ذره‌بینش را فقط برای تماشا دارد؛ سرنخ نمی‌خواهد.", "goal", "rare",
         "case_no_hint", 10, "۱۰ پرونده را بدون خریدن سرنخ حل کن"),
    Item("ex_weekend", "avatar", "استاد آخر هفته", "قهوه، تخته‌ی پرونده و یک معمای بزرگ؛ همین.", "goal", "rare",
         "weekly_solved", 3, "۳ پرونده‌ی آخر هفته را حل کن"),
    Item("ex_partner", "avatar", "شریک ناصری", "سایه‌ای پشت سرش ایستاده که همه‌چیز را می‌داند.", "goal", "epic",
         "story_chapter", 5, "فصل ۵ داستان را تمام کن"),
    Item("ex_champion", "avatar", "قهرمان هفته", "تاج برگ و جام؛ هفته را او برد.", "goal", "legendary",
         "weekly_top3", 1, "جزو ۳ کارآگاه اول هفته شو"),
    Item("ex_alchemist", "avatar", "پیرِ کیمیاگر", "آزمایشگاهش پر از رازهایی است که هنوز کسی نفهمیده.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_alchemist"]),
    Item("ex_journalist", "avatar", "خبرنگار شب", "دوربین و دفترچه؛ خبر اول را همیشه او می‌گیرد.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_journalist"]),
    Item("ex_qajar", "avatar", "بازرس دوران قاجار", "کلاه فینه و سبیل پرپشت؛ از زمانی که پرونده‌ها با شمع خوانده می‌شد.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_qajar"]),
    Item("ex_cat", "avatar", "بازرس و گربه‌ی سیاه", "گربه‌اش همیشه یک قدم جلوتر از مظنون است.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_cat"]),
    Item("ex_chef", "avatar", "سرآشپز سایه‌ها", "چاقویش را فقط برای آشپزی نگه نمی‌دارد.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_chef"]),
    Item("ex_shadow", "avatar", "بازرس سایه", "کسی چهره‌اش را ندیده، ولی همه جواب‌هایش را دیده‌اند.", "shop", "legendary",
         price=eco.AVATAR_PRICE["ex_shadow"]),
    Item("ex_diva", "avatar", "ستاره‌ی صحنه‌ی نوآر", "نور روی او می‌ماند، حتی وقتی چراغ‌ها خاموش می‌شود.", "shop", "legendary",
         price=eco.AVATAR_PRICE["ex_diva"]),
    Item("ex_gold", "avatar", "کارآگاه طلایی", "کت سرمه‌ای و منگوله‌های زر؛ بالاترین نشان شهر.", "shop", "legendary",
         price=eco.AVATAR_PRICE["ex_gold"]),
    Item("ex_fisherman", "avatar", "ماهیگیر بندر", "فانوس دستش است و شب را از روی موج‌ها می‌خواند.", "shop", "rare",
         price=eco.AVATAR_PRICE["ex_fisherman"]),
    Item("ex_taxi", "avatar", "راننده‌ی تاکسی شب", "فلاسک چای و شهری که همه‌ی رازهایش را پشت شیشه دیده.", "shop", "rare",
         price=eco.AVATAR_PRICE["ex_taxi"]),
    Item("ex_librarian", "avatar", "کتابدار قدیمی", "کتابی روی دستش باز است و جواب هر معما لای یکی از صفحه‌هاست.", "shop", "rare",
         price=eco.AVATAR_PRICE["ex_librarian"]),
    Item("ex_keeper", "avatar", "نگهبان کلیدها", "دسته‌کلید و فانوس؛ هر دری که بسته شد، او می‌داند چرا.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_keeper"]),
    Item("ex_writer", "avatar", "نویسنده‌ی شب", "کاغذهای مچاله، پیپ و ماه؛ پایان داستان را همیشه او زودتر می‌داند.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_writer"]),
    Item("ex_watchmaker", "avatar", "ساعت‌ساز", "هر چرخ‌دنده یک ساعت است و هر ساعت یک شاهد.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_watchmaker"]),
    Item("ex_forensic", "avatar", "پزشکی‌قانونی", "ذره‌بین و اثر انگشت؛ دروغ را از روی خطوط انگشت می‌خواند.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_forensic"]),
    Item("ex_rainman", "avatar", "مرد زیر باران", "کاپشن خیس و چراغ کوچه؛ پرونده‌ها شب‌های بارانی باز می‌شوند.", "shop", "epic",
         price=eco.AVATAR_PRICE["ex_rainman"]),
    Item("ex_masked", "avatar", "مرد نقاب‌دار", "نقابش را برنداشته، ولی همه‌ی نقاب‌های دیگر را برداشته است.", "shop", "legendary",
         price=eco.AVATAR_PRICE["ex_masked"]),
    Item("ex_cyber", "avatar", "کارآگاه آینده", "عینک هوشمند و پهپاد؛ شهر فردا هم رازهایی دارد.", "shop", "legendary",
         price=eco.AVATAR_PRICE["ex_cyber"]),
]

FRAMES: list[Item] = [
    Item("frame_brass", "frame", "برنجی", "حلقه‌ی ساده‌ی برنجی، برای همه.", "free"),
    Item("frame_bronze", "frame", "برنزی", "نشان کارآگاهِ باتجربه.", "goal", "rare", "rank", 5, "به درجه‌ی «کارآگاه» برس"),
    Item("frame_silver", "frame", "نقره‌ای", "نشان سربازرس‌ها.", "goal", "epic", "rank", 11, "به درجه‌ی «سربازرس» برس"),
    Item("frame_gold", "frame", "طلایی", "چهار الماس برای افسانه‌ها.", "goal", "legendary", "rank", 17, "به درجه‌ی «افسانه» برس"),
    Item("frame_ember", "frame", "اخگر", "شعله‌ای که شب‌های پیاپی روشن مانده.", "goal", "epic", "best_streak", 14,
         "۱۴ شب پشت سر هم پرونده‌ی روز را حل کن"),
    # long streak rewards (Amin, 16 Oct 2026): permanent, never sold, drawn in code (app/lib/widgets/avatar_frame.dart)
    Item("frame_blaze", "frame", "شعله", "حلقه‌ی آتشی که ۶۰ شب پیاپی خاموش نشد.", "goal", "epic", "best_streak", 60,
         "۶۰ شب پشت سر هم پرونده‌ی روز را حل کن"),
    Item("frame_inferno", "frame", "آتشفشان", "دو حلقه‌ی گداخته؛ ۲۰۰ شب بی‌وقفه.", "goal", "legendary", "best_streak", 200,
         "۲۰۰ شب پشت سر هم پرونده‌ی روز را حل کن"),
    Item("frame_eternal", "frame", "شعله‌ی جاودان", "یک سال کامل، هر شب. کمتر کسی به این قاب می‌رسد.", "goal", "legendary",
         "best_streak", 365, "۳۶۵ شب پشت سر هم پرونده‌ی روز را حل کن"),
    Item("frame_tape", "frame", "نوار پلیس", "نوار زرد و مشکی دور صحنه‌ی ۵۰ پرونده.", "goal", "epic", "cases_solved", 50,
         "۵۰ پرونده حل کن"),
    Item("frame_loupe", "frame", "ذره‌بین طلایی", "برای ۳ کارآگاه اول هفته.", "goal", "legendary", "weekly_top3", 1,
         "جزو ۳ کارآگاه اول هفته شو"),
    # culprit album (Amin, 16 Oct 2026): permanent, never sold, drawn in code; one per number of completed album groups
    Item("frame_album", "frame", "قاب آلبوم", "قاب اولین گروه کامل‌شده‌ی آلبوم مجرم‌ها.", "goal", "rare", "album_groups", 1,
         "یک گروه از آلبوم مجرم‌ها را کامل کن"),
    Item("frame_album_noir", "frame", "قاب نوآر آلبوم", "چهار گروه کامل از آلبوم مجرم‌ها؛ هر قاب یک پرونده‌ی بسته.", "goal", "epic",
         "album_groups", 4, "چهار گروه از آلبوم مجرم‌ها را کامل کن"),
    Item("frame_fingerprint", "frame", "اثر انگشت", "حلقه‌ای از خط‌های شکسته‌ی اثر انگشت.", "shop", "rare",
         price=eco.FRAME_PRICE["frame_fingerprint"]),
    Item("frame_blinds", "frame", "پرده‌ی کرکره‌ای", "نور نوآر از لابه‌لای کرکره.", "shop", "rare",
         price=eco.FRAME_PRICE["frame_blinds"]),
    Item("frame_cuffs", "frame", "دستبند", "زنجیر و دستبند؛ مظنون فرار نمی‌کند.", "shop", "epic",
         price=eco.FRAME_PRICE["frame_cuffs"]),
    Item("frame_stamp", "frame", "مهر «حل شد»", "مهر قرمز پایان هر پرونده.", "shop", "epic",
         price=eco.FRAME_PRICE["frame_stamp"]),
    Item("frame_neon", "frame", "نئون", "دو حلقه‌ی نور فیروزه‌ای و ارغوانی.", "shop", "epic",
         price=eco.FRAME_PRICE["frame_neon"]),
    Item("frame_royal", "frame", "سلطنتی", "حلقه‌ی زر، تاج و جواهر.", "shop", "legendary",
         price=eco.FRAME_PRICE["frame_royal"]),
    Item("frame_scroll", "frame", "طومار مهرشده", "طومار کهنه با مهر موم قرمز.", "shop", "rare",
         price=eco.FRAME_PRICE["frame_scroll"]),
    Item("frame_chain", "frame", "زنجیر و قفل", "زنجیر سنگین و قفلی که فقط کارآگاه کلیدش را دارد.", "shop", "epic",
         price=eco.FRAME_PRICE["frame_chain"]),
    Item("frame_piano", "frame", "پیانو", "کلیدهای سیاه و سفید دور یک صورت‌حساب شبانه.", "shop", "epic",
         price=eco.FRAME_PRICE["frame_piano"]),
    Item("frame_siren", "frame", "آژیر", "چراغ‌های قرمز و آبی پلیس.", "shop", "epic",
         price=eco.FRAME_PRICE["frame_siren"]),
    Item("frame_ice", "frame", "یخ", "کریستال‌های یخ‌زده و دانه‌های برف.", "shop", "epic",
         price=eco.FRAME_PRICE["frame_ice"]),
    Item("frame_laurel", "frame", "تاج برگ و ذره‌بین", "تاج برگ طلایی با ذره‌بین بالای سر.", "shop", "legendary",
         price=eco.FRAME_PRICE["frame_laurel"]),
    Item("frame_moon", "frame", "ماه و ستاره", "هلال ماه و ستاره‌های آسمان شب.", "shop", "legendary",
         price=eco.FRAME_PRICE["frame_moon"]),
    Item("frame_persian", "frame", "نگارگری فیروزه‌ای", "گل و بوته‌ی ایرانی با فیروزه و زر.", "shop", "legendary",
         price=eco.FRAME_PRICE["frame_persian"]),
]
# ---------------------------------------------------------------- monthly frames (Amin, 4 Dec 2026)
# One frame per Persian month, the year written on its plate (the app draws it): the season pass gives the running month's
# frame as its last paid reward; once the month is over it is sold for coins (a missed month can still be bought).
# Id: frame_m<year><month>, e.g. frame_m140509 = Azar 1405. Months 1405 and 1406 are not leap years (Esfand has 29 days).
MONTH_NAMES = ["فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور", "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند"]
_YEAR_START = {1405: date(2026, 3, 21), 1406: date(2027, 3, 21)}   # 1 Farvardin
_MONTHS = [(1405, m) for m in range(9, 13)] + [(1406, m) for m in range(1, 13)]


def _fa_digits(n: int) -> str:
    return str(n).translate(str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹"))


def month_frame_id(year: int, month: int) -> str:
    return f"frame_m{year}{month:02d}"


def _month_len(month: int) -> int:
    return 31 if month <= 6 else 30 if month <= 11 else 29


def month_last_day(year: int, month: int) -> date:
    start = _YEAR_START[year] + timedelta(days=sum(_month_len(m) for m in range(1, month)))
    return start + timedelta(days=_month_len(month) - 1)


MONTH_FRAMES: dict[str, tuple[int, int]] = {month_frame_id(y, m): (y, m) for y, m in _MONTHS}
FRAMES += [Item(month_frame_id(y, m), "frame", f"قاب {MONTH_NAMES[m - 1]} {_fa_digits(y)}",
                "قاب ماهانه‌ی دفتر کارآگاه؛ سال روی پلاکش نوشته شده.", "month", "legendary", price=eco.MONTH_FRAME_PRICE)
           for y, m in _MONTHS]


def month_ended(item_id: str, today: date | None = None) -> bool:
    """True when the month of a monthly frame is over (only then it is sold)."""
    from . import content, gameclock
    ym = MONTH_FRAMES.get(item_id)
    if ym is None:
        return False
    return (today or gameclock.calendar_day(content.now_local())) > month_last_day(*ym)


BY_ID = {i.id: i for i in AVATARS + FRAMES}
FREE_IDS = {i.id for i in AVATARS + FRAMES if i.how == "free"}


def avatar_key(p: Player) -> str:
    """The avatar id to show: the chosen one, or (old profiles) the portrait from the old index."""
    return p.avatar_id or f"det_{(p.avatar or 0) % FREE_AVATARS + 1:02d}"


def frame_key(p: Player) -> str:
    return p.avatar_frame if p.avatar_frame in BY_ID else DEFAULT_FRAME


def metrics(p: Player, story_chapter: int = 0) -> dict[str, int]:
    st = p.stats or {}
    return {"cases_solved": p.cases_solved or 0, "best_streak": max(p.best_streak or 0, p.streak or 0),
            "rank": eco.rank_of(p.xp or 0) + 1, "case_3stars": int(st.get("case_3stars", 0)),
            "case_no_hint": int(st.get("case_no_hint", 0)), "weekly_solved": int(st.get("weekly_solved", 0)),
            "weekly_top3": int(st.get("weekly_top3", 0)), "album_groups": int(st.get("album_groups", 0)),
            "story_chapter": story_chapter}


async def story_chapter_done(session: AsyncSession, p: Player) -> int:
    """The highest finished story chapter of season 1 (0 if none)."""
    rows = (await session.execute(select(StoryProgress.chapter).where(
        StoryProgress.player_id == p.id, StoryProgress.season == 1, StoryProgress.finished_at.is_not(None)))).scalars().all()
    return max(rows, default=0)


async def owned_rows(session: AsyncSession, p: Player) -> dict[tuple[str, str], str]:
    rows = (await session.execute(select(PlayerAvatar.kind, PlayerAvatar.avatar_id, PlayerAvatar.how).where(
        PlayerAvatar.player_id == p.id))).all()
    return {(k, a): h for k, a, h in rows}


async def grant(session: AsyncSession, p: Player, item: Item, how: str) -> bool:
    """Adds the item for the player. False if they already had it (safe when two requests race)."""
    dialect = session.bind.dialect.name if session.bind is not None else "sqlite"
    insert = pg_insert if dialect == "postgresql" else sqlite_insert
    res = await session.execute(insert(PlayerAvatar).values(
        player_id=p.id, kind=item.kind, avatar_id=item.id, how=how).on_conflict_do_nothing(
        index_elements=["player_id", "kind", "avatar_id"]))
    return bool(res.rowcount)


async def check_goals(session: AsyncSession, p: Player, gains) -> None:
    """Unlocks every goal avatar/frame whose number is reached (kept forever). Caller commits."""
    owned = await owned_rows(session, p)
    pending = [i for i in AVATARS + FRAMES if i.how == "goal" and (i.kind, i.id) not in owned]
    if not pending:
        return
    chapter = await story_chapter_done(session, p) if any(i.metric == "story_chapter" for i in pending) else 0
    m = metrics(p, chapter)
    for i in pending:
        if m[i.metric] >= i.target and await grant(session, p, i, "goal"):
            gains.avatars.append({"id": i.id, "kind": i.kind, "title": i.title})


def catalog(p: Player, owned: dict[tuple[str, str], str], chapter: int) -> dict:
    m = metrics(p, chapter)
    cur_avatar, cur_frame = avatar_key(p), frame_key(p)

    def row(i: Item) -> dict:
        have = i.how == "free" or (i.kind, i.id) in owned
        # a monthly frame is shown as a shop item (the app buys it like one); the server decides when it is for sale
        out = {"id": i.id, "title": i.title, "story": i.story, "rarity": i.rarity, "how": "shop" if i.how == "month" else i.how,
               "price": i.price,
               "owned": have, "equipped": i.id == (cur_avatar if i.kind == "avatar" else cur_frame)}
        if i.how == "goal":
            out["goal"] = i.goal
            out["target"] = i.target
            out["progress"] = i.target if have else min(i.target, m[i.metric])
        return out

    return {"coins": p.coins, "avatar": cur_avatar, "frame": cur_frame,
            "avatars": [row(i) for i in AVATARS], "frames": [row(i) for i in FRAMES if i.how != "month" or (i.kind, i.id) in owned or month_ended(i.id)]}
