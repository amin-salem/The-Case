"""Database tables. All times are stored as UTC (without timezone info)."""
import uuid
from datetime import datetime, timezone
from typing import Any

from sqlalchemy import JSON, Boolean, DateTime, ForeignKey, Index, Integer, String, UniqueConstraint, false, true
from sqlalchemy.orm import Mapped, mapped_column

from .db import Base


def utcnow() -> datetime:
    return datetime.now(timezone.utc).replace(tzinfo=None)


def new_id() -> str:
    return uuid.uuid4().hex


class Player(Base):
    __tablename__ = "players"
    __table_args__ = (
        Index("ix_players_referred_by", "referred_by"),  # the invite status lists the players I invited
        Index("ix_players_created_at", "created_at"),    # admin funnel: signups per day
        Index("ix_players_last_seen", "last_seen"),      # admin funnel / overview: active in the last 24 h / 7 days
        Index("ix_players_stars_total", "stars_total"),  # the all-time board: order and rank counting
        Index("ix_players_streak", "streak"),            # the streak board
    )

    id: Mapped[str] = mapped_column(String(32), primary_key=True, default=new_id)
    secret_hash: Mapped[str] = mapped_column(String(64))
    token_gen: Mapped[int] = mapped_column(Integer, default=0)  # +1 logs out old phones
    device_id: Mapped[str] = mapped_column(String(128), index=True)
    app_version: Mapped[int] = mapped_column(Integer, default=0)

    nickname: Mapped[str] = mapped_column(String(24), default="")
    avatar: Mapped[int] = mapped_column(Integer, default=0)  # detective portrait index (old apps; see avatar_id)
    avatar_id: Mapped[str] = mapped_column(String(24), default="", server_default="")  # det_01, ex_cat ... ("" = from avatar)
    avatar_frame: Mapped[str] = mapped_column(String(24), default="frame_brass", server_default="frame_brass")
    invite_code: Mapped[str] = mapped_column(String(12), unique=True, index=True)
    referred_by: Mapped[str | None] = mapped_column(String(32), nullable=True)
    invites_rewarded: Mapped[int] = mapped_column(Integer, default=0)
    # set once the inviter has been paid (or refused) for this player's invitation (see anticheat.maybe_pay_referral)
    referral_paid: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())

    # permanent account (optional)
    email: Mapped[str | None] = mapped_column(String(120), unique=True, nullable=True)
    password_hash: Mapped[str | None] = mapped_column(String(200), nullable=True)
    secure_rewarded: Mapped[bool] = mapped_column(Boolean, default=False)
    # phone-secured account: only a keyed hash of the number is stored, plus the last 4 digits to show the player
    phone_hash: Mapped[str | None] = mapped_column(String(64), unique=True, nullable=True)
    phone_last4: Mapped[str | None] = mapped_column(String(4), nullable=True)
    phone_verified_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    feed_seen_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)  # messages hub: everything older is read

    # wallet & perks (the server is the boss of coins: nothing to cheat on the phone)
    coins: Mapped[int] = mapped_column(Integer, default=0)
    no_ads: Mapped[bool] = mapped_column(Boolean, default=False)
    vip_until: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    vip_full_until: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)   # VIP with the whole archive (app/vip.py)

    # daily habit
    streak: Mapped[int] = mapped_column(Integer, default=0)
    best_streak: Mapped[int] = mapped_column(Integer, default=0)
    last_daily_solved: Mapped[str] = mapped_column(String(10), default="")  # YYYY-MM-DD (Tehran)
    last_login_reward: Mapped[str] = mapped_column(String(10), default="")
    login_day: Mapped[int] = mapped_column(Integer, default=0, server_default="0")  # 1..7 in the calendar
    streak_freezes: Mapped[int] = mapped_column(Integer, default=0, server_default="0")  # streak insurance held
    # the last_daily_solved value a streak repair wrote; while it is unchanged the player has not played since the
    # repair, so no second repair is offered (app/streakrepair.py)
    streak_repair_mark: Mapped[str] = mapped_column(String(10), default="", server_default="")
    ad_day: Mapped[str] = mapped_column(String(10), default="")
    ad_count: Mapped[int] = mapped_column(Integer, default=0)
    cases_solved: Mapped[int] = mapped_column(Integer, default=0)
    stars_total: Mapped[int] = mapped_column(Integer, default=0)

    xp: Mapped[int] = mapped_column(Integer, default=0, server_default="0")  # detective rank comes from this
    stats: Mapped[dict | None] = mapped_column(JSON, nullable=True)  # lifetime counters (achievements)

    # daily missions
    last_chest_day: Mapped[str] = mapped_column(String(10), default="", server_default="")
    chest_streak: Mapped[int] = mapped_column(Integer, default=0, server_default="0")  # days in a row, all done
    chests: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    warrants: Mapped[int] = mapped_column(Integer, default=0, server_default="0")  # story mode «حکم بازرسی»

    # what the app reports about itself (POST /v1/me/client); validated and bounded by ClientInfoIn
    client_version: Mapped[str] = mapped_column(String(24), default="", server_default="")
    client_build: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    platform: Mapped[str] = mapped_column(String(16), default="", server_default="")
    os_version: Mapped[str] = mapped_column(String(32), default="", server_default="")
    device_model: Mapped[str] = mapped_column(String(48), default="", server_default="")
    install_source: Mapped[str] = mapped_column(String(64), default="", server_default="")  # installer package, build 79+
    client_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)

    banned: Mapped[bool] = mapped_column(Boolean, default=False)
    # app tester (set by the admin): sees the story while it is closed to everyone and never appears on a leaderboard
    tester: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())
    # the admin hid this duplicate account of a device (services/duplicates.hide): off boards and counts, deleted for good
    # 30 days later when nobody used it; None = a normal account
    hidden_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    last_seen: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class CaseProgress(Base):
    """One player working on one case."""

    __tablename__ = "case_progress"
    __table_args__ = (
        UniqueConstraint("player_id", "case_id", name="uq_progress"),
        Index("ix_progress_case_solved", "case_id", "solved"),
        Index("ix_progress_rank", "case_id", "stars", "seconds"),
        Index("ix_progress_opened_at", "opened_at"),      # admin funnel: activity by day
        Index("ix_progress_finished_at", "finished_at"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    case_id: Mapped[str] = mapped_column(String(16))
    unlocked: Mapped[bool] = mapped_column(Boolean, default=False)  # archive cases are bought
    opened_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    hints: Mapped[int] = mapped_column(Integer, default=0)      # hints bought (0..3)
    attempts: Mapped[int] = mapped_column(Integer, default=0)   # wrong accusations
    solved: Mapped[bool] = mapped_column(Boolean, default=False)
    failed: Mapped[bool] = mapped_column(Boolean, default=False)
    stars: Mapped[int] = mapped_column(Integer, default=0)
    seconds: Mapped[int] = mapped_column(Integer, default=0)    # time to solve
    was_daily: Mapped[bool] = mapped_column(Boolean, default=False)  # finished as "today's case"
    day: Mapped[str] = mapped_column(String(10), default="")    # Tehran day it was finished
    finished_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    proof_misses: Mapped[int] = mapped_column(Integer, default=0, server_default="0")  # right suspect, wrong proof
    first_accused: Mapped[str | None] = mapped_column(String(16), nullable=True)  # for "what others thought"
    seen: Mapped[list | None] = mapped_column(JSON, nullable=True)  # suspects interrogated (ids)
    # solving time = only the time the case screen was really open (the app reports it in ticks)
    active_seconds: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    last_tick_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    # anti-cheat: False = solved without enough investigation (1 star, no leaderboard place)
    ranked: Mapped[bool] = mapped_column(Boolean, default=True, server_default=true())
    # investigation depth reported by the app: distinct evidence ids opened, and "suspect:question" keys asked.
    # None = the app never reported (an old app). Bounded to 80 entries each (anticheat.merge_depth).
    cards_opened: Mapped[list | None] = mapped_column(JSON, nullable=True)
    questions_asked: Mapped[list | None] = mapped_column(JSON, nullable=True)
    # a lost case shows its answer only from this time (UTC); None = at once
    reveal_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    # the player's wrong accusations in order: [{"s": suspect, "e": evidence, "m": motive|None, "r": kind}] (at most 10)
    wrong_tries: Mapped[list | None] = mapped_column(JSON, nullable=True)
    # weekend case: [{s, e, c}] evidence cards shown to suspects (c = chapter index when shown)
    shows: Mapped[list | None] = mapped_column(JSON, nullable=True)
    # weekend format 3, night 1: the one try at «کی دروغ می‌گه؟»: {"pick": suspect id, "ok": bool, "reward": coins}
    night1: Mapped[dict | None] = mapped_column(JSON, nullable=True)
    # 25 Oct 2026: stars given back once to an honest solve that the old strict anti-cheat had capped to 1 star
    # (POST /admin/anticheat-restore). Set in the same UPDATE ... WHERE stars_restored = false, so it can only happen once.
    stars_restored: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())
    # opened by a friend's gift (app/gifts.py). Not `unlocked`: a gifted case played on its own night stays ranked
    gifted: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())


class Purchase(Base):
    """A Cafe Bazaar purchase. purchase_token is unique so it can't be used twice."""

    __tablename__ = "purchases"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    product_id: Mapped[str] = mapped_column(String(64))
    purchase_token: Mapped[str] = mapped_column(String(255), unique=True)
    status: Mapped[str] = mapped_column(String(16))  # granted|rejected|refunded
    grants: Mapped[list] = mapped_column(JSON, default=list)
    raw: Mapped[dict] = mapped_column(JSON, default=dict)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class CoinLog(Base):
    """Every change of a player's coins (for support and fraud checks)."""

    __tablename__ = "coin_log"
    __table_args__ = (Index("ix_coin_log_reason", "reason"),)  # admin counts of update_bonus:<n> and promo:<case> rows (migration 0036)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(String(32), index=True)
    amount: Mapped[int] = mapped_column(Integer)
    reason: Mapped[str] = mapped_column(String(48))
    balance: Mapped[int] = mapped_column(Integer)
    at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class InboxItem(Base):
    __tablename__ = "inbox"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    title: Mapped[str] = mapped_column(String(80))
    message: Mapped[str] = mapped_column(String(400), default="")
    grants: Mapped[list] = mapped_column(JSON, default=list)
    source: Mapped[str] = mapped_column(String(24), default="admin")
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    expires_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    claimed_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)


class Broadcast(Base):
    __tablename__ = "broadcasts"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    title: Mapped[str] = mapped_column(String(80))
    message: Mapped[str] = mapped_column(String(400), default="")
    grants: Mapped[list] = mapped_column(JSON, default=list)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    expires_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)


class BroadcastClaim(Base):
    __tablename__ = "broadcast_claims"
    __table_args__ = (UniqueConstraint("broadcast_id", "player_id", name="uq_bc_claim"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    broadcast_id: Mapped[int] = mapped_column(ForeignKey("broadcasts.id", ondelete="CASCADE"))
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    claimed_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class TransferCode(Base):
    __tablename__ = "transfer_codes"

    code: Mapped[str] = mapped_column(String(16), primary_key=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime)
    used: Mapped[bool] = mapped_column(Boolean, default=False)


class ConfigValue(Base):
    __tablename__ = "config"

    key: Mapped[str] = mapped_column(String(64), primary_key=True)
    value: Mapped[Any] = mapped_column(JSON, nullable=True)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class Event(Base):
    __tablename__ = "events"
    __table_args__ = (Index("ix_events_name_ts", "name", "ts"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(String(32), index=True)
    name: Mapped[str] = mapped_column(String(48))
    props: Mapped[dict] = mapped_column(JSON, default=dict)
    ts: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class RiddleAnswer(Base):
    """One player and one quick riddle of one day: opened with coins (if not free) and answered once."""

    __tablename__ = "riddle_answers"
    __table_args__ = (UniqueConstraint("player_id", "day", "riddle_id", name="uq_riddle_answer"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    day: Mapped[str] = mapped_column(String(10))           # Tehran day of the set
    riddle_id: Mapped[str] = mapped_column(String(16))
    unlocked: Mapped[bool] = mapped_column(Boolean, default=False)  # bought with coins
    choice: Mapped[int | None] = mapped_column(Integer, nullable=True)  # None = not answered yet, -1 = time ran out
    correct: Mapped[bool] = mapped_column(Boolean, default=False)
    seconds: Mapped[int] = mapped_column(Integer, default=0)
    at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class MissionDay(Base):
    """A player's counters for one Tehran day (what daily missions watch) and whether the chest was opened."""

    __tablename__ = "mission_days"
    __table_args__ = (UniqueConstraint("player_id", "day", name="uq_mission_day"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    day: Mapped[str] = mapped_column(String(10))
    counts: Mapped[dict] = mapped_column(JSON, default=dict)
    claimed: Mapped[bool] = mapped_column(Boolean, default=False)


class PlayerAchievement(Base):
    __tablename__ = "player_achievements"
    __table_args__ = (UniqueConstraint("player_id", "achievement_id", name="uq_player_achievement"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    achievement_id: Mapped[str] = mapped_column(String(32))
    at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class NicknameClaim(Base):
    """A taken detective name (app/nicknames.py): `key` is the normalised name; the primary key makes a name unique."""

    __tablename__ = "nickname_claims"

    key: Mapped[str] = mapped_column(String(40), primary_key=True)
    player_id: Mapped[str] = mapped_column(String(32), index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class PlayerAvatar(Base):
    """An avatar or a frame a player owns beyond the free ones (kind: avatar | frame; how: goal | shop | admin)."""

    __tablename__ = "player_avatars"
    __table_args__ = (UniqueConstraint("player_id", "kind", "avatar_id", name="uq_player_avatar"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    kind: Mapped[str] = mapped_column(String(8), default="avatar", server_default="avatar")
    avatar_id: Mapped[str] = mapped_column(String(24))
    how: Mapped[str] = mapped_column(String(8), default="goal")
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class StreakRepair(Base):
    """One paid streak repair. UNIQUE (player, broken_after): the same break can never be repaired, or charged, twice."""

    __tablename__ = "streak_repairs"
    __table_args__ = (UniqueConstraint("player_id", "broken_after", name="uq_streak_repair"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    broken_after: Mapped[str] = mapped_column(String(10))   # last_daily_solved (publish date) before the missed case
    streak: Mapped[int] = mapped_column(Integer, default=0)  # the streak that was mended
    price: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class StoryProgress(Base):
    """One player and one story chapter: opened (free, by warrant, by waiting or for coins) and finished."""

    __tablename__ = "story_progress"
    __table_args__ = (UniqueConstraint("player_id", "season", "chapter", name="uq_story_progress"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    season: Mapped[int] = mapped_column(Integer)
    chapter: Mapped[int] = mapped_column(Integer)
    opened_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    finished_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    solved: Mapped[bool] = mapped_column(Boolean, default=False)
    stars: Mapped[int] = mapped_column(Integer, default=0)


class StoryState(Base):
    """Where a player is inside a story chapter's scenes (choices format): current scene, the choices made,
    the clues held and the relationship states. One row per player and chapter; sizes are bounded by the chapter."""

    __tablename__ = "story_state"
    __table_args__ = (UniqueConstraint("player_id", "chapter_id", name="uq_story_state"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    chapter_id: Mapped[str] = mapped_column(String(8))
    scene: Mapped[str] = mapped_column(String(24), default="")
    chosen: Mapped[list] = mapped_column(JSON, default=list)
    clues: Mapped[list] = mapped_column(JSON, default=list)
    relations: Mapped[dict] = mapped_column(JSON, default=dict)
    done: Mapped[bool] = mapped_column(Boolean, default=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class AdminLog(Base):
    """What the admin did from the panel (gifts, bans), for the record."""

    __tablename__ = "admin_log"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    action: Mapped[str] = mapped_column(String(32))
    target: Mapped[str] = mapped_column(String(48), default="")
    detail: Mapped[dict] = mapped_column(JSON, default=dict)


class RateHit(Base):
    """Rate limiter counters shared by all workers (strict limits). One row per bucket key and window start; lock rows
    ("lock:...") use window_start as the unlock time. Old rows are deleted hourly (services/ratelimit.py)."""

    __tablename__ = "rate_hits"
    __table_args__ = (Index("ix_rate_hits_window_start", "window_start"),)

    key: Mapped[str] = mapped_column(String(160), primary_key=True)
    window_start: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=False)
    count: Mapped[int] = mapped_column(Integer, default=0, server_default="0")


class CaseComment(Base):
    """A detective's comment (with 1-5 stars) on a case, or a reply to one. Nothing is public until the admin approves it.
    status: pending -> approved | rejected; an approved one can later be hidden. `slot` is "root" for the one comment a
    player may write per case (the unique constraint makes that atomic) and a fresh id for each reply."""

    __tablename__ = "case_comments"
    __table_args__ = (
        UniqueConstraint("case_id", "player_id", "slot", name="uq_comment_slot"),
        Index("ix_comments_case_status", "case_id", "status", "id"),
        Index("ix_comments_status", "status", "id"),
        Index("ix_comments_parent", "parent_id"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    case_id: Mapped[str] = mapped_column(String(16))
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    parent_id: Mapped[int | None] = mapped_column(Integer, nullable=True)
    slot: Mapped[str] = mapped_column(String(32), default="root")
    rating: Mapped[int] = mapped_column(Integer, default=0)  # 1..5 for a comment, 0 for a reply
    body: Mapped[str] = mapped_column(String(400), default="")
    status: Mapped[str] = mapped_column(String(10), default="pending")
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    reviewed_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)


class ReferralPayout(Base):
    """One paid invitation. The unique constraints make the limits atomic: an invited player is paid for once,
    one device pays out once, and an inviter has at most INVITE_PAID_PER_WEEK slots per week."""

    __tablename__ = "referral_payouts"
    __table_args__ = (UniqueConstraint("inviter_id", "week", "slot", name="uq_referral_slot"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    inviter_id: Mapped[str] = mapped_column(String(32), index=True)
    invitee_id: Mapped[str] = mapped_column(String(32), unique=True)
    device_id: Mapped[str] = mapped_column(String(128), unique=True)
    week: Mapped[str] = mapped_column(String(10))
    slot: Mapped[int] = mapped_column(Integer)
    paid_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class PhoneCode(Base):
    """One SMS code sent to a phone (stored as a keyed hash). Short-lived; a few wrong tries burn it."""

    __tablename__ = "phone_codes"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    phone_hash: Mapped[str] = mapped_column(String(64), index=True)
    purpose: Mapped[str] = mapped_column(String(8))  # "secure" (add to this account) | "login" (new device)
    player_id: Mapped[str | None] = mapped_column(String(32), nullable=True)
    code_hash: Mapped[str] = mapped_column(String(64))
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    expires_at: Mapped[datetime] = mapped_column(DateTime)
    attempts: Mapped[int] = mapped_column(Integer, default=0)
    used: Mapped[bool] = mapped_column(Boolean, default=False)


class WeekLeague(Base):
    """A snapshot, taken once at the start of a week, of the league each player competes in that week (see
    weekboard.py). player_id "*" is the marker that the snapshot of that week exists. A player without a row plays in
    league 0. Never rewritten during the week, so every worker shows the same board."""

    __tablename__ = "week_leagues"
    __table_args__ = (Index("ix_week_leagues_week_league", "week", "league"),)

    week: Mapped[str] = mapped_column(String(10), primary_key=True)        # first game day of the week, YYYY-MM-DD
    player_id: Mapped[str] = mapped_column(String(32), primary_key=True)
    league: Mapped[int] = mapped_column(Integer, default=0)


class WeekSettlement(Base):
    """One row per paid week: the primary key makes paying a week twice impossible, even from two workers."""

    __tablename__ = "week_settlements"

    week: Mapped[str] = mapped_column(String(10), primary_key=True)
    at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    paid: Mapped[int] = mapped_column(Integer, default=0)        # how many players got a prize


class DailyDraw(Base):
    """One row per nightly case that has been drawn: the primary key makes a second draw impossible, even from two
    workers. winner_id is None when nobody qualified."""

    __tablename__ = "daily_draws"

    case_id: Mapped[str] = mapped_column(String(16), primary_key=True)
    winner_id: Mapped[str | None] = mapped_column(String(32), nullable=True)
    eligible: Mapped[int] = mapped_column(Integer, default=0)
    at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class PlayerTool(Base):
    """A player's stock of one kind of detective tool (app/tools.py). `count` is only ever changed by guarded SQL
    (UPDATE ... WHERE count >= 1 / an upsert), never read-modify-write. `free_used` is the one-time tutorial tool."""

    __tablename__ = "player_tools"

    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), primary_key=True)
    kind: Mapped[str] = mapped_column(String(16), primary_key=True)
    count: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    free_used: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())


class CaseToolUse(Base):
    """One tool used on one case: unique per player, case and kind (a tool can be used once per case), and it keeps the
    result, so the answer stays pinned on the case when the player comes back. Part of the investigation record."""

    __tablename__ = "case_tool_uses"
    __table_args__ = (UniqueConstraint("player_id", "case_id", "kind", name="uq_case_tool_use"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    case_id: Mapped[str] = mapped_column(String(16))
    kind: Mapped[str] = mapped_column(String(16))
    source: Mapped[str] = mapped_column(String(8))  # free | stock | coins
    result: Mapped[dict] = mapped_column(JSON, default=dict)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class CaseGuess(Base):
    """The player's first guess on a case, given BEFORE opening the evidence («به نظر تو کیه؟»): one row per player and
    case (unique, so it is written once and never changed), `suspect` is a suspect id or "?" for «نمی‌دونم». No text,
    no personal data; counted per case for the community percentages (app/guess.py)."""

    __tablename__ = "case_guesses"
    __table_args__ = (UniqueConstraint("player_id", "case_id", name="uq_case_guess"), Index("ix_case_guess_case", "case_id"))

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    case_id: Mapped[str] = mapped_column(String(16))
    suspect: Mapped[str] = mapped_column(String(16))
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class HuntState(Base):
    """One player in one «شکار سه‌روزه» (a three-day real-time special case, app/hunt.py): suspects held back with
    «منع خروج», evidence opened early with coins, and the one accusation. Unique per player and hunt, so two taps never
    make two rows; every change happens under the player's row lock (db.lock_players)."""

    __tablename__ = "hunt_states"
    __table_args__ = (UniqueConstraint("player_id", "hunt_id", name="uq_hunt_state"),
                      Index("ix_hunt_state_hunt_solved", "hunt_id", "solved"))

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    hunt_id: Mapped[str] = mapped_column(String(16))
    holds: Mapped[dict] = mapped_column(JSON, default=dict)     # suspect id -> times held (1 at most)
    early: Mapped[list] = mapped_column(JSON, default=list)     # drop ids opened early with coins
    accused: Mapped[str | None] = mapped_column(String(16), nullable=True)
    evidence: Mapped[str | None] = mapped_column(String(16), nullable=True)
    accused_minute: Mapped[int | None] = mapped_column(Integer, nullable=True)
    solved: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())
    stars: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class KikojaRun(Base):
    """One player on one «کی کجا؟» puzzle (app/kikoja.py): mistakes, bought hints, the result. Unique per player and puzzle, so
    two taps never make two rows; every change happens under the player's row lock (db.lock_players)."""

    __tablename__ = "kikoja_runs"
    __table_args__ = (UniqueConstraint("player_id", "puzzle_id", name="uq_kikoja_run"),
                      Index("ix_kikoja_run_puzzle_solved", "puzzle_id", "solved"),
                      Index("uq_kikoja_xp_day", "player_id", "xp_day", unique=True))

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), index=True)
    puzzle_id: Mapped[str] = mapped_column(String(8))
    mistakes: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    hints: Mapped[list] = mapped_column(JSON, default=list)     # bought hint kinds ("time", "pair")
    unlocked: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())   # a paid level opened for today (coins taken once)
    reopened: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())
    solved: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())
    stars: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    secs: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    reward: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    proof: Mapped[list] = mapped_column(JSON, default=list)     # [lie, con, wit ids] of the accepted accusation
    free_who_used: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())   # the run's one free wrong «who» is spent
    xp: Mapped[int] = mapped_column(Integer, default=0, server_default="0")          # experience this solve gave (kikoja_board.XP)
    xp_day: Mapped[str | None] = mapped_column(String(10), nullable=True)            # the day it was given for: unique per player
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class ShopClaim(Base):
    """A once-only thing of the shop (app/shop.py): the daily offer of a day, a season pass, the first VIP month, the
    first-purchase ×2 of a coin pack. The primary key makes a second claim impossible, even from two workers."""

    __tablename__ = "shop_claims"

    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), primary_key=True)
    key: Mapped[str] = mapped_column(String(48), primary_key=True)
    data: Mapped[dict] = mapped_column(JSON, default=dict)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class SeasonProgress(Base):
    """A detective's points in one season of «دفتر کارآگاه» (app/season.py). Changed only by an atomic upsert."""

    __tablename__ = "season_progress"

    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), primary_key=True)
    season: Mapped[str] = mapped_column(String(16), primary_key=True)
    points: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class FriendLink(Base):
    """«دوستان» (app/friends.py): player_id asked or befriended friend_id. A request is one row not accepted yet; a
    friendship is two accepted rows. The primary key makes a doubled tap harmless."""

    __tablename__ = "friend_links"
    __table_args__ = (Index("ix_friend_links_friend", "friend_id", "accepted"),)

    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), primary_key=True)
    friend_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"), primary_key=True)
    accepted: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class Gift(Base):
    """One paid «هدیه به دوست» (app/gifts.py). player_id is the sender. `code` is used once; (player_id, request_id) makes
    a repeated purchase request pay once."""

    __tablename__ = "gifts"
    __table_args__ = (UniqueConstraint("code", name="uq_gift_code"),
                      UniqueConstraint("player_id", "request_id", name="uq_gift_request"),
                      Index("ix_gifts_sender", "player_id", "created_at"),
                      Index("ix_gifts_receiver", "redeemed_by", "redeemed_at"))

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    player_id: Mapped[str] = mapped_column(ForeignKey("players.id", ondelete="CASCADE"))
    case_id: Mapped[str] = mapped_column(String(16))
    code: Mapped[str] = mapped_column(String(12))
    request_id: Mapped[str] = mapped_column(String(24))
    price: Mapped[int] = mapped_column(Integer)
    redeemed_by: Mapped[str | None] = mapped_column(String(32), nullable=True)
    redeemed_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
