"""Cases: today's case (free), the archive (bought with coins), hints and accusations."""
import logging
from datetime import timezone

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import and_, func, or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from .. import anticheat as ac
from .. import shop, vip
from .. import casestats, content, gameclock, picks as picks_mod, progress, ratings, streakrepair, weekboard, welcome
from ..cache import TTLCache
from ..services import case_reset
from .. import economy as eco
from ..content import Case
from ..config import get_settings
from ..db import get_session, lock_players
from ..models import CaseProgress, Player, utcnow
from ..schemas import (AccuseIn, AccuseOut, CaseOut, CaseRow, CasesOut, GainsOut, HintOut, LiarIn, LiarOut, PicksOut, PickOut, PreviewOut, ProgressOut, SeenIn, SeenOut,
                       ShowIn, ShowOut, StatsOut, SuspectStat, TickIn, TickOut, UnlockIn)
from ..security import current_player
from ..util import add_coins
from .common import fast_json, vip_active
from .story import finish as story_finish, story_extra

router = APIRouter(prefix="/v1/cases", tags=["cases"])
log = logging.getLogger("cases")


MAX_WRONG_NOTES = 10


def _note_wrong(p: CaseProgress, body, kind: str) -> None:
    """Remember a wrong accusation (bounded) so the app can show it in red, now and after the case is solved."""
    tries = list(p.wrong_tries or [])
    if len(tries) < MAX_WRONG_NOTES:
        tries.append({"s": body.suspect, "e": body.evidence, "m": body.motive, "r": kind, "v": 2})
        p.wrong_tries = tries  # a new list, so the change is saved


def _wrong_tries_out(p: CaseProgress | None) -> list[dict]:
    """Old hasty/wrong_suspect pairs encoded whether the culprit was selected.
    Treat both legacy kinds as inconclusive; only version-2 investigated refusals
    may rule a suspect out. Never expose the internal history version marker.
    """
    out = []
    for t in (p.wrong_tries or []) if p else []:
        kind = t.get("r", "inconclusive")
        if kind == "hasty" or (kind == "wrong_suspect" and t.get("v") != 2):
            kind = "inconclusive"
        out.append({"s": t.get("s", ""), "e": t.get("e", ""), "m": t.get("m"), "r": kind})
    return out


NEUTRAL_REACTION = "اینو دیدم، ولی چیزی برای گفتن ندارم."


def _weekly_live(c: Case) -> bool:
    """A weekend case is "live" until it closes; after that it is an archive case (higher price, normal rewards)."""
    return content.is_weekly(c.id) and content.now_local() < content.weekly_closes_at(c)


def _unlock_cost(c: Case, p: CaseProgress | None = None, offers: welcome.Offers = welcome.NONE, picks: int = 0) -> int:
    """Archive price by difficulty; a case the player LOST costs more to open again (second chance).
    `offers` are the one-time first-days prices of a new player (welcome.py); weekend cases never get them."""
    weekend = content.is_weekly(c.id)
    if c.id in offers.promo and not (p and (p.failed or p.solved)):
        return 0   # a promo window (services/promo.py): free to open for a new detective
    if p is not None and p.failed and not p.solved and not content.is_story(c.id):
        base = eco.reopen_lost_cost(c.data.get("difficulty"), weekend=weekend)
        return base if weekend else welcome.reopen_cost(base, offers)
    if picks > 0 and not content.is_story(c.id):
        return 0   # one of the VIP's ten cases (app/vip.py)
    base = eco.archive_unlock_cost(c.data.get("difficulty"), weekend=weekend)
    return base if weekend else welcome.archive_cost(base, c.data.get("difficulty"), offers)


def _free_until(c: Case, p: CaseProgress | None, offers: welcome.Offers) -> int:
    """Unix seconds until which this case is free to open for the player (a promo window); 0 when it is not, or he already
    opened, solved or lost it (the card in the app only shows what he can still take)."""
    end = offers.promo.get(c.id)
    if end is None or (p and (p.unlocked or p.gifted or p.solved or p.failed)):
        return 0
    return int(end.replace(tzinfo=timezone.utc).timestamp())


def _shows_allowed(c: Case) -> int:
    """Evidence shows to suspects: a few for every chapter that is open (all of them once the case is in the archive)."""
    start, now = content.opens_at(c), content.now_local()
    from datetime import timedelta
    opened = sum(1 for ch in c.data["chapters"] if start + timedelta(hours=ch.get("at_hours", 0)) <= now)
    return eco.WEEKEND_SHOWS_PER_CHAPTER * max(1, opened)


def _next_chapter_at(c: Case | None) -> int | None:
    """Unix time when the weekend case's next chapter opens (None when all are open)."""
    if c is None:
        return None
    from datetime import timedelta
    start, now = content.opens_at(c), content.now_local()
    later = [start + timedelta(hours=ch.get("at_hours", 0)) for ch in c.data["chapters"]]
    nxt = [t for t in later if t > now]
    return int(min(nxt).timestamp()) if nxt else None


def _reaction(c: Case, suspect: str, evidence: str) -> str:
    s = next((x for x in c.data["suspects"] if x["id"] == suspect), None) or {}
    return (s.get("reactions") or {}).get(evidence) or NEUTRAL_REACTION


def _progress_out(c: Case, p: CaseProgress | None) -> ProgressOut:
    hints = p.hints if p else 0
    attempts = p.attempts if p else 0
    return ProgressOut(hints=c.hints[:hints], attempts=attempts,
                       attempts_left=max(0, eco.MAX_ATTEMPTS - attempts),
                       solved=bool(p and p.solved), failed=bool(p and p.failed), stars=p.stars if p else 0,
                       hint_costs=eco.HINT_COSTS, answer_at=ac.answer_at_ts(p),
                       wrong_tries=_wrong_tries_out(p),
                       shows=[{"s": x["s"], "e": x["e"], "t": _reaction(c, x["s"], x["e"])} for x in (p.shows or [])]
                       if content.is_weekly(c.id) and p else [],
                       shows_left=max(0, _shows_allowed(c) - len(p.shows or [])) if content.is_weekly(c.id) and p else 0,
                       night1=_night1_out(c, p))


def _night1_out(c: Case, p: CaseProgress | None) -> dict | None:
    """The player's night-1 answer with the reveal (the card and the explanation); None until answered."""
    n1 = c.data.get("night1")
    if not p or not p.night1 or not isinstance(n1, dict):
        return None
    return {**p.night1, "liar": n1["liar"], "card": n1["card"], "explanation": content.readable(n1["explanation"], c.data)}


async def _progress(session: AsyncSession, player_id: str, case_id: str) -> CaseProgress | None:
    return await session.scalar(select(CaseProgress).where(
        CaseProgress.player_id == player_id, CaseProgress.case_id == case_id))


def _opened_case(case_id: str, player: Player) -> Case:
    if content.is_story(case_id):
        c = content.story_by_id(case_id)
        if c is None or not content.story_open_for(player):
            raise HTTPException(404, "no_case")
        return c
    if content.is_intro(case_id):
        c = content.intro_by_id(case_id)
        if c is None or not get_settings().intro_case_enabled:
            raise HTTPException(404, "no_case")
        return c
    if content.is_weekly(case_id):
        c = content.weekly_by_id(case_id)
        if c is None or content.opens_at(c) > content.now_local():
            raise HTTPException(404, "no_case")
        return c
    c = content.by_id(case_id)
    if c is None or content.opens_at(c) > content.now_local():  # same as "c not in content.opened()", without the list
        raise HTTPException(404, "no_case")
    return c


def _missed_between(last_solved: str, c: Case) -> int | None:
    """How many daily cases came between the last one solved (by publish date) and c.
    0 = c is the very next case; None = nothing solved before (or unknown). (Shared with the streak repair.)"""
    return streakrepair.missed_between(last_solved, c)


def add_active_time(p: CaseProgress, seconds: int, now) -> int:
    """Adds time the app says the case was open. Never more than really passed since the last
    report (plus a little slack), and at most TICK_MAX per report. Returns what was added."""
    since = p.last_tick_at or p.opened_at
    real = int((now - since).total_seconds()) + 5 if since else seconds
    add = max(0, min(seconds, eco.TICK_MAX, real))
    p.active_seconds = (p.active_seconds or 0) + add
    p.last_tick_at = now
    return add


def intro_for(player: Player, p: CaseProgress | None) -> bool:
    """The free first case is offered to a player who has not solved any case yet, and stays for one who has opened it
    (so it can be finished or replayed). Off with INTRO_CASE_ENABLED=false."""
    if not get_settings().intro_case_enabled:
        return False
    return p is not None or (player.cases_solved or 0) == 0


def _is_today(c: Case, today: Case | None = ...) -> bool:
    """`today` may be passed by a caller that already knows today's case (the case list asks for 50 rows)."""
    t = content.todays_case() if today is ... else today
    return t is not None and t.id == c.id


def _can_open(c: Case, p: CaseProgress | None, player: Player, today: Case | None = ...) -> bool:
    if content.is_story(c.id):
        return p is not None  # a story chapter is opened on /v1/story, never bought here
    if content.is_intro(c.id):
        return True  # free for everyone who may see it (intro_for)
    if p is not None and p.failed and not p.solved:
        return False  # a LOST case stays closed for everybody (VIP too) until the second chance is paid for
    if content.is_weekly(c.id):
        if _weekly_live(c):
            return True  # the weekend case is free for everyone while it is open
        # once it closed it is an archive case (higher price), unless bought, played to the end, or VIP
        return vip.full_archive(player) or bool(p and (p.unlocked or p.solved or p.failed))
    return _is_today(c, today) or vip.full_archive(player) or bool(p and (p.unlocked or p.gifted or p.solved or p.failed))


_solvers = TTLCache("solver_counts", ttl=30, max_size=2)


async def _solver_counts(session: AsyncSession) -> dict[str, int]:
    """How many detectives solved each case: one aggregate over the whole progress table, the same for everybody
    and only decoration on the list, so it is shared for 30 s per worker instead of being run on every app start."""
    async def load():
        return {k: int(n) for k, n in (await session.execute(
            select(CaseProgress.case_id, func.count()).where(CaseProgress.solved.is_(True))
            .group_by(CaseProgress.case_id))).all()}
    return await _solvers.get_or_load("n", load)


@router.get("", response_model=CasesOut)  # the answer is already a validated model: sent as it is (fast_json)
async def list_cases(player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    opened = content.opened()
    mine = {p.case_id: p for p in (await session.execute(
        select(CaseProgress).where(CaseProgress.player_id == player.id))).scalars().all()}
    counts = await _solver_counts(session)
    rated = await ratings.summary(session)
    my_stars = await ratings.mine(session, player.id)
    today = content.todays_case()
    offers = await welcome.offers_for(session, player)
    picks = await vip.picks_left(session, player)

    def row(c: Case) -> CaseRow:
        p = mine.get(c.id)
        s = c.summary()
        return CaseRow(**s, today=today is not None and c.id == today.id,
                       weekend=content.is_weekly(c.id), locked=not _can_open(c, p, player, today), unlock_cost=_unlock_cost(c, p, offers, picks),
                       free_until=_free_until(c, p, offers),
                       base_solve_rewards={stars: eco.solve_reward(c.data.get("difficulty"), stars, live_weekend=_weekly_live(c) and not (p and (p.unlocked or (p.failed and not p.solved)))) for stars in (1, 2, 3)},
                       solved=bool(p and p.solved), failed=bool(p and p.failed),
                       started=bool(p and not p.solved and not p.failed),
                       stars=p.stars if p else 0, solvers=int(counts.get(c.id, 0)),
                       rating_avg=rated.get(c.id, (0.0, 0, 0))[0], rating_count=rated.get(c.id, (0.0, 0, 0))[1],
                       comment_count=rated.get(c.id, (0.0, 0, 0))[2], my_rating=my_stars.get(c.id, 0),
                       suspect_count=len(c.data.get("suspects") or []))

    intro_c = content.intro_by_id(content.INTRO_ID) if intro_for(player, mine.get(content.INTRO_ID)) else None
    archive = [row(c) for c in reversed(opened) if today is None or c.id != today.id]
    now = content.now_local()
    # expired weekend cases join the archive (newest first by publish date)
    archive += [row(c) for c in content.weekly_cases() if content.weekly_closes_at(c) <= now]
    archive.sort(key=lambda r: r.publish, reverse=True)
    weekly = content.current_weekly()
    return fast_json(CasesOut(today=row(today) if today else None,
                              next_case_at=int(content.next_case_at().timestamp()), archive=archive,
                              weekly=row(weekly) if weekly else None,
                              intro=row(intro_c) if intro_c else None,
                              weekly_closes_at=int(content.weekly_closes_at(weekly).timestamp()) if weekly else None,
                              weekly_next_chapter_at=_next_chapter_at(weekly),
                              weekly_format=int(weekly.data.get("format", 0)) if weekly else 0))


@router.get("/picks", response_model=PicksOut)  # declared before "/{case_id}"
async def archive_picks(player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """«پیشنهاد برای تو»: up to 3 unsolved archive cases, each with one real reason (picks.py). An empty list = no section.
    Fails open: any error answers an empty list, never a broken archive screen."""
    try:
        today = content.todays_case()
        pool = [c for c in content.opened() if today is None or c.id != today.id]
        category_of = {c.id: c.data.get("category", "") for c in pool}
        candidates = [{"id": c.id, "number": c.number, "category": c.data.get("category", ""),
                       "difficulty": c.data["difficulty"]} for c in pool]
        chosen = await picks_mod.picks_for(session, player.id, candidates, category_of, await ratings.summary(session))
        if not chosen:
            return PicksOut()
        by_id = {c.id: c for c in pool}
        offers = await welcome.offers_for(session, player)
        mine = {p.case_id: p for p in (await session.execute(
            select(CaseProgress).where(CaseProgress.player_id == player.id,
                                       CaseProgress.case_id.in_([x["case_id"] for x in chosen])))).scalars().all()}
        picks = await vip.picks_left(session, player)
        return PicksOut(picks=[PickOut(**x, unlock_cost=_unlock_cost(by_id[x["case_id"]], mine.get(x["case_id"]), offers, picks))
                               for x in chosen])
    except Exception:
        log.exception("archive picks failed")
        return PicksOut()


@router.get("/{case_id}/preview", response_model=PreviewOut)
async def preview(case_id: str, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """The preview sheet of a case that is not open yet (a locked archive case). Only the opening text and the faces:
    no evidence, no statements, nothing of the solution. It never opens or creates progress and never charges."""
    c = _opened_case(case_id, player)
    suspects, evidence = c.data.get("suspects") or [], c.data.get("evidence") or []
    if content.is_weekly(c.id) and _weekly_live(c):
        seen = content.visible_suspect_ids(c)
        suspects = [x for x in suspects if x["id"] in seen]
        hidden = {e for ch in c.data["chapters"][content.chapters_open(c):] for e in ch.get("evidence", [])}
        evidence = [e for e in evidence if e["id"] not in hidden]
    rate, minutes = await casestats.numbers(session, c.id)
    return PreviewOut(id=c.id, intro=c.data.get("intro", ""), faces=[x.get("avatar") or {} for x in suspects],
                      suspect_count=len(suspects), evidence_count=len(evidence), solve_rate=rate, typical_minutes=minutes)


@router.get("/{case_id}", response_model=CaseOut)
async def get_case(case_id: str, player: Player = Depends(current_player),
                   session: AsyncSession = Depends(get_session)):
    c = _opened_case(case_id, player)
    p = await _progress(session, player.id, c.id)
    if not _can_open(c, p, player):
        if content.is_story(c.id):
            raise HTTPException(409, "chapter_locked")
        raise HTTPException(402, {"error": "locked", "cost": _unlock_cost(c, p, await welcome.offers_for(session, player), await vip.picks_left(session, player)),
                                  "lost": bool(p and p.failed)})
    if p is None:
        p = CaseProgress(player_id=player.id, case_id=c.id, opened_at=utcnow())
        session.add(p)
        try:
            await session.commit()
        except IntegrityError:  # opened twice at the same moment
            await session.rollback()
            p = await _progress(session, player.id, c.id)
    data = content.weekly_public(c) if content.is_weekly(c.id) else c.public()
    if content.is_story(c.id):
        for k in (*content.STORY_FIELDS, "partner_hints", "scenes", "ending", "board"):
            data.pop(k, None)
        data["story"] = story_extra(c, p)
    if ac.answer_visible(p):
        # solved, or lost and the answer is public now; card ids («e5») in the explanation become card titles
        data["solution"] = {**c.data["solution"], "explanation": content.readable(c.data["solution"].get("explanation", ""), c.data)}
    # every player sees suspects and evidence in their own order (ids unchanged)
    seed = f"{player.id}:{c.id}"
    for k in ("suspects", "evidence"):
        if isinstance(data.get(k), list):
            data[k] = ac.shuffled(data[k], f"{seed}:{k}")
    return fast_json(CaseOut(case=data, progress=_progress_out(c, p), today=_is_today(c)))


@router.post("/{case_id}/unlock", response_model=CaseOut)
async def unlock(case_id: str, body: UnlockIn | None = None, player: Player = Depends(current_player),
                 session: AsyncSession = Depends(get_session)):
    c = _opened_case(case_id, player)
    p = await _progress(session, player.id, c.id)
    if content.is_story(c.id) and p is None:
        raise HTTPException(409, "chapter_locked")
    if not _can_open(c, p, player):
        # one transaction under the player lock, so a double tap or two workers can never charge twice
        await lock_players(session, [player.id])
        p = await _progress(session, player.id, c.id)
        if _can_open(c, p, player):
            return await get_case(case_id, player, session)  # the other request already opened it
        offers = await welcome.offers_for(session, player)
        picks = await vip.picks_left(session, player)
        cost = _unlock_cost(c, p, offers, picks)
        # a promo window comes first: it must not use up one of the VIP's ten
        pick = cost == 0 and picks > 0 and _unlock_cost(c, p, offers) > 0
        if body is not None and body.expected_cost is not None and body.expected_cost != cost:
            raise HTTPException(409, {"error": "price_changed", "cost": cost})
        if player.coins < cost:
            raise HTTPException(402, {"error": "not_enough_coins", "need": cost})
        lost = bool(p and p.failed and not p.solved)
        promo_free = cost == 0 and not lost and not pick   # a promo window
        if pick:
            await shop.claim(session, player.id, f"vippick:{c.id}")
        await add_coins(session, player, -cost, f"{'reopen' if lost else 'vip' if pick else 'promo' if promo_free else 'unlock'}:{c.id}")
        if p is None:
            p = CaseProgress(player_id=player.id, case_id=c.id)
            session.add(p)
        if lost:
            # the second chance: a fresh set of tries; hints already bought and the notes stay, a paid retry is unranked
            log.info("lost_case_reopened case=%s cost=%d", c.id, cost)
            p.failed, p.attempts, p.proof_misses, p.finished_at, p.reveal_at = False, 0, 0, None, None
            p.ranked = False
        elif pick:
            log.info("vip_case_opened case=%s", c.id)
        elif promo_free:
            log.info("promo_case_opened case=%s", c.id)   # no mission/achievement credit: nothing was bought
        else:
            await progress.record(session, player, case_unlock=1)
        p.unlocked = True
        p.opened_at = utcnow()
        p.last_tick_at = None
        await session.commit()
    return await get_case(case_id, player, session)


@router.post("/{case_id}/hint", response_model=HintOut)
async def buy_hint(case_id: str, player: Player = Depends(current_player),
                   session: AsyncSession = Depends(get_session)):
    c = _opened_case(case_id, player)
    p = await _progress(session, player.id, c.id)
    if p is None or not _can_open(c, p, player):
        raise HTTPException(409, "open_case_first")
    if p.solved or p.failed:
        raise HTTPException(409, "case_finished")
    if p.hints >= len(c.hints):
        raise HTTPException(409, "no_more_hints")
    cost = 0 if (p.hints == 0 and vip_active(player)) else eco.HINT_COSTS[p.hints]
    if player.coins < cost:
        raise HTTPException(402, {"error": "not_enough_coins", "need": cost})
    if cost:
        await add_coins(session, player, -cost, f"hint{p.hints + 1}:{c.id}")
    hint = c.hints[p.hints]
    p.hints += 1
    gains = await progress.record(session, player, hint=1)
    await session.commit()
    return HintOut(hint=hint, coins=player.coins, progress=_progress_out(c, p), gains=GainsOut(**gains.out()))


async def _daily_rank(session: AsyncSession, case_id: str, stars: int, seconds: int) -> int:
    better = await session.scalar(select(func.count()).select_from(CaseProgress)
                                  .join(Player, Player.id == CaseProgress.player_id).where(
        CaseProgress.case_id == case_id, CaseProgress.solved.is_(True), CaseProgress.was_daily.is_(True),
        CaseProgress.ranked.is_(True), ac.visible_player(),
        or_(CaseProgress.stars > stars, and_(CaseProgress.stars == stars, CaseProgress.seconds < seconds))))
    return int(better or 0) + 1


@router.post("/{case_id}/accuse", response_model=AccuseOut)
async def accuse(case_id: str, body: AccuseIn, player: Player = Depends(current_player),
                 session: AsyncSession = Depends(get_session)):
    # One accusation at a time per player: the streak, the insurance, the coins and "was it solved already" are read and
    # written under the player lock, so two simultaneous solves can never settle or pay twice (31 Oct 2026).
    player = (await lock_players(session, [player.id]))[player.id]
    c = _opened_case(case_id, player)
    p = await _progress(session, player.id, c.id)
    if p is None or not _can_open(c, p, player):
        raise HTTPException(409, "open_case_first")
    if p.solved or p.failed:
        raise HTTPException(409, "case_finished")
    # weekend case: accusing is allowed from chapter 1 (a right early accusation pays a bonus, a wrong one costs a try)
    fmt2 = content.is_weekly(c.id) and c.data.get("format") in (2, 3)
    if content.is_weekly(c.id) and body.suspect in {s["id"] for s in c.data["suspects"]} \
            and body.suspect not in content.visible_suspect_ids(c):
        raise HTTPException(404, "no_suspect")  # the newcomer of chapter 2 cannot be accused on night 1
    if fmt2 and not body.motive:
        raise HTTPException(422, "how_needed")

    explanation = content.readable(c.data["solution"]["explanation"], c.data)
    add_active_time(p, body.extra_seconds, utcnow())  # once per accusation, before the judging below
    depth_before = ac.depth_snapshot(p)
    ac.merge_depth(p, c, body.cards, body.asks)
    ac.log_depth("accuse", c.id, player.id, depth_before, body.cards, body.asks, p, player.app_version or 0)
    today_case = _is_today(c)
    today = gameclock.game_day(content.now_local()).isoformat()  # the GAME day it was finished (app/gameclock.py)
    if p.first_accused is None and body.suspect in {s["id"] for s in c.data["suspects"]}:
        p.first_accused = body.suspect  # the player's first instinct, for the "what others thought" stats

    weekly = content.is_weekly(c.id)
    weekly_open = _weekly_live(c)
    # an expired weekend case in the archive pays like a normal archive case; so does a PAID second chance on the live one
    # (Amin, 31 Oct 2026): it costs the weekend archive price, pays archive coins, and never counts for the weekly board
    live = weekly_open and not p.unlocked
    right_motive = not weekly or body.motive == c.data["solution"].get("motive")
    # two-part accusation (format 2): who + why/how. Culprit right = solved (3 stars if the second part is right too,
    # at most 2 if not); culprit wrong = a try is lost and the case stays open. Older cases: culprit + proof + motive.
    if fmt2 and body.suspect == c.culprit or (not fmt2 and body.suspect == c.culprit and body.evidence in c.proof and right_motive):
        now = utcnow()
        p.solved, p.finished_at, p.day, p.was_daily = True, now, today, today_case
        # apps that report their open time are timed by it; older apps by the clock since opening
        p.seconds = max(1, p.active_seconds) if p.active_seconds else max(1, int((now - p.opened_at).total_seconds()))
        natural = eco.stars_for(p.hints, p.attempts, p.proof_misses or 0)
        if fmt2 and not right_motive:
            natural = min(natural, 2)
        # proof of investigation: without enough time and interrogations it is still solved, but 1 star, no place
        proven = ac.proof_ok(p, c)
        paid_retry = (today_case or weekly_open) and bool(p.unlocked)  # today's case played again after a loss: pays and counts, but no board place
        depth_pass, depth_why = ac.depth_ok(p, c)
        p.stars, p.ranked = (natural if proven else 1), proven and not paid_retry and depth_pass
        unranked_reason = "retry" if paid_retry else "time" if not proven else "depth" if not depth_pass else ""
        if proven and not paid_retry and not depth_pass:
            # solved with full stars and coins, but no board place: too little real investigation
            d = ac.depth_summary(p, c)
            log.info("anticheat depth_unranked case=%s why=%s cards=%d questions=%d proof=%s active=%s", c.id, depth_why,
                     d["evidence"], d["questions"], d["proof_opened"], p.active_seconds)
        if not proven:
            log.info("anticheat unproven_solve case=%s active=%s seen=%d capped=%s", c.id, p.active_seconds,
                     len(p.seen or []), natural > 1)
        reward = eco.solve_reward(c.data.get("difficulty"), p.stars, live_weekend=live)
        early_bonus = 0
        if live and right_motive and content.now_local() < content.weekly_all_open_at(c):
            early_bonus = eco.WEEKLY_EARLY_BONUS  # solved before the last chapter opened
            reward += early_bonus
        freezes_used, badge, milestone, streak_up, warrant_step = 0, None, None, False, None
        if today_case:
            reward += eco.DAILY_BONUS
            # the streak counts daily cases in a row (by case, not by calendar day,
            # because a daily case stays "today's case" from 21:00 to 21:00)
            mine = c.publish.isoformat()
            if player.last_daily_solved != mine:
                # settle the calendar first (app/streakrepair.py): insurance spent for the missed nights, a broken
                # streak marked. Under the player lock, so two simultaneous solves can never spend it twice.
                st = streakrepair.settle(player)
                freezes_used = st["covered"]
                if player.last_daily_solved != mine:
                    if _missed_between(player.last_daily_solved, c) == 0:
                        player.streak += 1
                        base = st["base"]
                    else:
                        player.streak, base = 1, 0
                    player.best_streak = max(player.best_streak, player.streak)
                    player.last_daily_solved = mine
                    streak_up = True
                    # rewards fire by CROSSING a threshold above `base` (the last value already rewarded), so a jump
                    # over 7 (covered nights + this one) pays once and never twice
                    reward += eco.STREAK_BONUS * (player.streak // eco.STREAK_BONUS_EVERY - base // eco.STREAK_BONUS_EVERY)
                    badge = streakrepair.crossed(base, player.streak, eco.STREAK_BADGES)
                    milestone = streakrepair.crossed(base, player.streak, eco.STREAK_MILESTONES)  # the apps celebrate every step (badge is only 7/30/100)
                    warrant_step = streakrepair.crossed(base, player.streak, eco.STREAK_WARRANTS)
                    player.stats = {**(player.stats or {}), "streak_paid": player.streak}
        # story warrants are scarce (economy.warrants_for_solve): the first solve ever, a streak milestone, every
        # second live weekend case. Tonight's case and the daily missions no longer give one.
        warrants = eco.warrants_for_solve(first_ever=(player.cases_solved or 0) == 0, streak_up=streak_up,
                                          streak=warrant_step or player.streak, live=live,
                                          live_solved_before=int((player.stats or {}).get("weekly_solved", 0)))
        # a case the admin reset (services/case_reset.py) can be solved again, but pays and counts nothing twice
        replay = case_reset.was_reset(player, c.id)
        if replay:
            reward = early_bonus = warrants = 0
        player.cases_solved += 1
        player.stars_total += p.stars
        if reward:
            await add_coins(session, player, reward, f"solve:{c.id}")
        xp = eco.WEEKLY_XP[p.stars] if live else eco.XP_CASE[p.stars] + (eco.XP_DAILY_BONUS if today_case else 0)
        if replay:
            xp = 0
        early = today_case and (content.now_local() - content.opens_at(c)).total_seconds() <= 30 * 60
        counters = dict(case_solved=1, daily_solved=int(today_case),
                        case_3stars=int(p.stars == 3), case_no_hint=int(p.hints == 0),
                        first_try=int(p.attempts == 0 and not p.proof_misses), fast5=int(p.seconds <= 300),
                        fast2=int(p.seconds <= 120 and not weekly), early_daily=int(early), weekly_solved=int(live),
                        weekend_night1=int(early_bonus > 0))
        gains = await progress.record(session, player, xp=xp, warrants=warrants, **({} if replay else counters))
        await story_finish(session, player.id, c.id, p)
        await session.commit()
        _solvers.clear()  # this worker shows the new solver count at once; the others within 30 s
        weekboard.invalidate()  # include the new nightly/weekend stars even when this player's row was cached
        await ac.maybe_pay_referral(player.id)
        rank = (await _daily_rank(session, c.id, p.stars, p.seconds)
                if today_case and p.ranked and ac.is_visible(player) else None)
        return AccuseOut(result="solved", unranked=not p.ranked, stars_capped=natural > p.stars,
                         ranked=p.ranked, unranked_reason=unranked_reason, depth=ac.depth_summary(p, c),
                         attempts_left=eco.MAX_ATTEMPTS - p.attempts, stars=p.stars,
                         reward=reward, coins=player.coins, streak=streakrepair.shown_streak(player), explanation=explanation,
                         culprit=c.culprit, proof=sorted(c.proof), rank=rank, progress=_progress_out(c, p),
                         seconds=p.seconds, hints_used=p.hints, freezes_used=freezes_used, badge=badge, streak_milestone=milestone,
                         gains=GainsOut(**gains.out()), story=story_extra(c, p) if content.is_story(c.id) else None,
                         early_bonus=early_bonus, how_right=right_motive if fmt2 else None)

    # right person but not the evidence that proves it (or, in the weekly case, the wrong motive):
    # the first few times it costs a star, not a try
    near = "wrong_motive" if body.evidence in c.proof else "wrong_proof"
    investigated = ac.proof_ok(p, c)
    if investigated and body.suspect == c.culprit and (p.proof_misses or 0) < eco.FREE_PROOF_MISSES:
        p.proof_misses = (p.proof_misses or 0) + 1
        _note_wrong(p, body, near)
        await session.commit()
        return AccuseOut(result=near, attempts_left=eco.MAX_ATTEMPTS - p.attempts, coins=player.coins,
                         streak=streakrepair.shown_streak(player), progress=_progress_out(c, p))
    p.attempts += 1
    # Before investigation, ALL rejected accusations have the same public result
    # and history shape. Neither the verdict nor metadata identifies the culprit.
    result = (near if body.suspect == c.culprit else "wrong_suspect") if investigated else "inconclusive"
    _note_wrong(p, body, result)
    if p.attempts >= eco.MAX_ATTEMPTS:
        p.failed, p.finished_at, p.day = True, utcnow(), today
        p.reveal_at = ac.reveal_time(c, ac.now_utc())  # the answer stays secret until then
        gains = await progress.record(session, player, xp=eco.XP_CASE_FAILED, case_failed=1)
        await story_finish(session, player.id, c.id, p)
        await session.commit()
        shown = ac.answer_visible(p)
        return AccuseOut(result="failed", attempts_left=0, coins=player.coins, streak=streakrepair.shown_streak(player),
                         explanation=explanation if shown else None, culprit=c.culprit if shown else None,
                         proof=sorted(c.proof) if shown else [], answer_at=ac.answer_at_ts(p),
                         progress=_progress_out(c, p), hints_used=p.hints, gains=GainsOut(**gains.out()),
                         story=story_extra(c, p) if content.is_story(c.id) else None)
    await session.commit()
    return AccuseOut(result=result, attempts_left=eco.MAX_ATTEMPTS - p.attempts, coins=player.coins,
                     streak=streakrepair.shown_streak(player), progress=_progress_out(c, p))


@router.post("/{case_id}/show", response_model=ShowOut)
async def show_evidence(case_id: str, body: ShowIn, player: Player = Depends(current_player),
                        session: AsyncSession = Depends(get_session)):
    """Weekend case: show one evidence card to one suspect and get what the suspect says. A few shows per opened
    chapter; showing the same card to the same suspect again is free (it only repeats the answer)."""
    c = _opened_case(case_id, player)
    if not content.is_weekly(c.id):
        raise HTTPException(404, "no_case")
    # the progress row is locked, so two requests at once cannot spend the same show twice
    p = await session.scalar(select(CaseProgress).where(
        CaseProgress.player_id == player.id, CaseProgress.case_id == c.id).with_for_update())
    if p is None or not _can_open(c, p, player):
        raise HTTPException(409, "open_case_first")
    if p.solved or p.failed:
        raise HTTPException(409, "case_finished")
    if body.suspect not in content.visible_suspect_ids(c):
        raise HTTPException(404, "no_suspect")  # unknown, or the newcomer of chapter 2 before it opens
    if body.evidence not in {e["id"] for e in content.weekly_public(c)["evidence"]}:
        raise HTTPException(404, "no_evidence")  # unknown, or its chapter is not open yet
    shows = list(p.shows or [])
    if not any(x["s"] == body.suspect and x["e"] == body.evidence for x in shows):
        if len(shows) >= _shows_allowed(c):
            raise HTTPException(409, "no_shows_left")
        shows.append({"s": body.suspect, "e": body.evidence})
        p.shows = shows  # a new list, so the change is saved
        await session.commit()
        log.info("weekend show case=%s used=%d", c.id, len(shows))
    out = _progress_out(c, p)
    return ShowOut(suspect=body.suspect, evidence=body.evidence, text=_reaction(c, body.suspect, body.evidence),
                   shows_left=out.shows_left, progress=out)


@router.post("/{case_id}/liar", response_model=LiarOut)
async def night1_liar(case_id: str, body: LiarIn, player: Player = Depends(current_player),
                      session: AsyncSession = Depends(get_session)):
    """Weekend format 3, night 1: «کی دروغ می‌گه؟». One try per player; only until chapter 2 opens. A right pick pays
    a small reward (economy.WEEKEND_LIAR_REWARD) once. The answer, the card that proves it and the explanation come
    back in `progress.night1` (right or wrong)."""
    c = _opened_case(case_id, player)
    if not content.is_weekly(c.id) or c.data.get("format") != 3:
        raise HTTPException(404, "no_case")
    # the progress row is locked: two taps at once cannot answer (and pay) twice
    p = await session.scalar(select(CaseProgress).where(
        CaseProgress.player_id == player.id, CaseProgress.case_id == c.id).with_for_update())
    if p is None or not _can_open(c, p, player):
        raise HTTPException(409, "open_case_first")
    if p.night1:
        raise HTTPException(409, "already_answered")
    if not content.night1_open(c):
        raise HTTPException(409, "night1_closed")
    if body.suspect not in content.visible_suspect_ids(c):
        raise HTTPException(404, "no_suspect")
    ok = body.suspect == c.data["night1"]["liar"]
    reward = eco.WEEKEND_LIAR_REWARD if ok and not case_reset.was_reset(player, c.id) else 0
    p.night1 = {"pick": body.suspect, "ok": ok, "reward": reward}
    if reward:
        await add_coins(session, player, reward, f"liar:{c.id}")
    await session.commit()
    log.info("weekend night1 case=%s ok=%s", c.id, ok)
    return LiarOut(ok=ok, reward=reward, coins=player.coins, progress=_progress_out(c, p))


@router.get("/{case_id}/stats", response_model=StatsOut)
async def stats(case_id: str, player: Player = Depends(current_player), session: AsyncSession = Depends(get_session)):
    """What everyone else thought: shown only after the player has finished the case (no spoilers)."""
    c = _opened_case(case_id, player)
    p = await _progress(session, player.id, c.id)
    if p is None or not (p.solved or p.failed):
        raise HTTPException(409, "finish_first")
    if p.failed and not p.solved:  # a lost case stays closed: no culprit, no crowd numbers, until the second chance is paid
        raise HTTPException(402, {"error": "locked", "cost": _unlock_cost(c, p, await welcome.offers_for(session, player)), "lost": True})
    firsts = dict((await session.execute(
        select(CaseProgress.first_accused, func.count()).where(
            CaseProgress.case_id == c.id, CaseProgress.first_accused.is_not(None))
        .group_by(CaseProgress.first_accused))).all())
    guessed = sum(firsts.values())
    finished_q = select(func.count()).select_from(CaseProgress).where(
        CaseProgress.case_id == c.id, or_(CaseProgress.solved.is_(True), CaseProgress.failed.is_(True)))
    finished = int(await session.scalar(finished_q) or 0)
    solved = int(await session.scalar(select(func.count()).select_from(CaseProgress).where(
        CaseProgress.case_id == c.id, CaseProgress.solved.is_(True))) or 0)
    first_try = int(await session.scalar(select(func.count()).select_from(CaseProgress).where(
        CaseProgress.case_id == c.id, CaseProgress.solved.is_(True), CaseProgress.attempts == 0)) or 0)

    def pct(n: int, of: int) -> int:
        return round(100 * n / of) if of else 0

    return StatsOut(players=finished, solved_pct=pct(solved, finished), first_try_pct=pct(first_try, finished),
                    culprit="" if ac.answer_pending(p) else c.culprit,
                    suspects=[SuspectStat(id=s["id"], pct=pct(int(firsts.get(s["id"], 0)), guessed))
                              for s in c.data["suspects"]])


@router.post("/{case_id}/seen", response_model=SeenOut)
async def seen(case_id: str, body: SeenIn, player: Player = Depends(current_player),
               session: AsyncSession = Depends(get_session)):
    """The app says a suspect's interrogation was opened (for the "interrogate everyone" mission)."""
    c = _opened_case(case_id, player)
    p = await _progress(session, player.id, c.id)
    if p is None or not _can_open(c, p, player):
        raise HTTPException(409, "open_case_first")
    ids = [s["id"] for s in c.data["suspects"]]
    if content.is_weekly(c.id):
        ids = [i for i in ids if i in content.visible_suspect_ids(c)]  # the newcomer counts once chapter 2 is open
    if body.suspect not in ids:
        raise HTTPException(404, "no_suspect")
    before = set(p.seen or [])
    after = before | {body.suspect}
    # The weekend mission counts the suspects a player talks to *today*, even ones already met on an
    # earlier day (a player who solved the case still has to be able to finish it).
    daily_new = 0
    if content.is_weekly(c.id):
        day = content.mission_day_str()
        stats = dict(player.stats or {})
        wk = stats.get("wk_seen") or {}
        today_ids = set(wk.get("ids", [])) if wk.get("day") == day else set()
        key = f"{c.id}:{body.suspect}"
        if key not in today_ids:
            daily_new = 1
            stats["wk_seen"] = {"day": day, "ids": sorted(today_ids | {key})}
            player.stats = stats
    gains = None
    if after != before or daily_new:
        new = len(after - before)
        if new:
            p.seen = sorted(after)
        gains = await progress.record(session, player, suspect_seen=new, weekly_seen=daily_new,
                                      interrogate_all=int(bool(new) and after >= set(ids)))
        await session.commit()
    return SeenOut(seen=len(after), total=len(ids), gains=GainsOut(**gains.out()) if gains else GainsOut())


@router.post("/{case_id}/tick", response_model=TickOut)
async def tick(case_id: str, body: TickIn, player: Player = Depends(current_player),
               session: AsyncSession = Depends(get_session)):
    """The app reports, every half minute and when leaving, how long the case screen was open."""
    c = _opened_case(case_id, player)
    p = await _progress(session, player.id, c.id)
    if p is None:
        raise HTTPException(409, "open_case_first")
    if not (p.solved or p.failed):
        add_active_time(p, body.seconds, utcnow())
        depth_before = ac.depth_snapshot(p)
        ac.merge_depth(p, c, body.cards, body.asks)
        ac.log_depth("tick", c.id, player.id, depth_before, body.cards, body.asks, p, player.app_version or 0)
        await session.commit()
    return TickOut(active_seconds=p.active_seconds or 0)

