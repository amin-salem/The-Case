"""Real-money purchases: the app sends the store's purchase token (Myket or Bazaar); the server
checks it with that store and adds coins / perks to the server wallet."""
import logging

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from .. import economy as eco, shop
from ..db import get_session, lock_players
from ..config import get_settings
from ..models import Player, Purchase, utcnow
from ..schemas import VerifyIn, VerifyOut
from ..security import current_player
from ..services.bazaar import BazaarClient, PurchaseCheck, get_bazaar
from ..services.myket import MyketClient, get_myket
from ..util import from_ts, ts
from .common import vip_active

router = APIRouter(prefix="/v1/purchases", tags=["purchases"])
log = logging.getLogger("purchases")


def _out(player: Player, status: str, added: int = 0, consume: bool = False, reason: str = "") -> VerifyOut:
    return VerifyOut(status=status, reason=reason, coins=player.coins, added=added,
                     no_ads=player.no_ads or vip_active(player), vip_until=ts(player.vip_until), consume=consume)


@router.post("/verify", response_model=VerifyOut)
async def verify(body: VerifyIn, player: Player = Depends(current_player),
                 session: AsyncSession = Depends(get_session),
                 bazaar: BazaarClient = Depends(get_bazaar), myket: MyketClient = Depends(get_myket)):
    prod = eco.PRODUCTS.get(body.product_id)
    if prod is None:
        raise HTTPException(422, "unknown_product")
    consume = prod.kind == "consumable"
    existing = await session.scalar(select(Purchase).where(Purchase.purchase_token == body.purchase_token))
    if existing is not None and existing.player_id != player.id:
        # 28 Oct 2026: a REFUSED or refunded row (the store check failed at that time) must not lock a paid token to the
        # account that tried first: the buyer may have reinstalled or signed in on another account. Only a granted
        # token belongs to its owner. The take-over is one conditional UPDATE, so two accounts cannot both win.
        took = 0
        if existing.status != "granted":
            took = (await session.execute(
                update(Purchase).where(Purchase.id == existing.id, Purchase.player_id == existing.player_id,
                                       Purchase.status != "granted").values(player_id=player.id)
                .execution_options(synchronize_session=False))).rowcount
            await session.commit()
        if not took:
            return _out(player, "rejected", reason="token_used")
        log.info("purchase token moved from a refused attempt to the paying account product=%s", body.product_id)
        await session.refresh(existing)
    if existing is not None and existing.product_id != body.product_id:
        if existing.status == "granted":
            return _out(player, "rejected", reason="wrong_product")
        existing.product_id = body.product_id   # a refused attempt under another product name: the store check decides now
    if existing is not None and existing.status == "granted" and prod.kind != "subscription":
        return _out(player, "already_granted", consume=consume)

    if body.store == "myket":
        check = await myket.check_inapp(body.product_id, body.purchase_token, payload=player.id)
    elif get_settings().env == "prod" and get_settings().bazaar_mode == "fake":
        check = PurchaseCheck(valid=False, reason="store_not_configured")  # never accept test tokens in production
    else:
        check = (await bazaar.check_subscription(body.product_id, body.purchase_token) if prod.kind == "subscription"
                 else await bazaar.check_inapp(body.product_id, body.purchase_token))
    # one line per decision, no personal data (28 Oct 2026: paid purchases were refused and nobody could see why)
    log.info("purchase verify store=%s product=%s valid=%s reason=%s bazaar_status=%s", body.store, body.product_id,
             check.valid, check.reason or "-", (check.raw or {}).get("post_status", "-"))
    if check.reason.startswith(("bazaar_unreachable", "store_unreachable")):
        raise HTTPException(503, "store_unreachable_try_later")
    if check.valid and check.consumed and existing is None and body.store == "myket":
        # already used up in the store but unknown here (e.g. the account was deleted): never grant twice
        check = PurchaseCheck(valid=False, reason="already_consumed", raw=check.raw)
    if not check.valid:
        if existing is None:
            existing = Purchase(player_id=player.id, product_id=body.product_id,
                                purchase_token=body.purchase_token, status="rejected")
            session.add(existing)
        existing.status = "refunded" if check.refunded else "rejected"
        existing.raw = {**(check.raw or {}), "reason": check.reason or "invalid"}
        await session.commit()
        return _out(player, "rejected", reason=check.reason or "invalid")

    # delivery happens under the player's row lock, and the token is read again there: two requests never both deliver
    try:
        await lock_players(session, [player.id])
        existing = await session.scalar(select(Purchase).where(Purchase.purchase_token == body.purchase_token)
                                        .execution_options(populate_existing=True))
        if existing is not None and existing.player_id != player.id:
            await session.rollback()
            await session.refresh(player)
            return _out(player, "rejected", reason="token_used")
        renewal = existing is not None and existing.status == "granted"
        if renewal and existing.product_id != body.product_id:
            await session.rollback()
            await session.refresh(player)
            return _out(player, "rejected", reason="wrong_product")
        if renewal and prod.kind != "subscription":
            await session.rollback()
            await session.refresh(player)
            return _out(player, "already_granted", consume=consume)
        added, grants = (0, []) if renewal else await shop.grant_product(session, player, prod)
        if prod.kind == "subscription" and check.valid_until_ms:
            until = from_ts(check.valid_until_ms // 1000)
            if player.vip_until is None or until > player.vip_until:
                player.vip_until = until
            grants.append({"type": "vip_until", "ts": ts(player.vip_until)})
        if existing is None:
            existing = Purchase(player_id=player.id, product_id=body.product_id,
                                purchase_token=body.purchase_token, status="granted")
            session.add(existing)
        existing.product_id = body.product_id
        existing.status, existing.grants, existing.raw = "granted", grants, {**check.raw, "store": body.store}
        await session.commit()
    except IntegrityError:
        await session.rollback()
        await session.refresh(player)
        winner = await session.scalar(select(Purchase).where(Purchase.purchase_token == body.purchase_token))
        if winner is None or winner.player_id != player.id:
            return _out(player, "rejected", reason="token_used")
        if winner.product_id != body.product_id:
            return _out(player, "rejected", reason="wrong_product")
        return _out(player, "already_granted", consume=consume)
    return _out(player, "granted", added=added, consume=consume)
