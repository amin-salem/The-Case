"""«پرونده» game server.

Run locally:   uvicorn app.main:app --reload
API docs:      http://127.0.0.1:8000/docs
"""
import logging
import asyncio
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.exception_handlers import request_validation_exception_handler
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware

from . import cheatreport, content, db, gameclock, rewards, riddles, weekboard
from .config import get_settings
from .version import VERSION

log = logging.getLogger("main")
from . import site
from .routers import admin, admin_ui, analytics, avatars as avatar_routes, auth, cases, comments, inbox, leaderboard, meta, pages, phone, profile, purchases
from .routers import tools as tool_routes
from .routers import friends as friend_routes
from .routers import album as album_routes
from .routers import guess as guess_routes
from .routers import achievements as achievement_routes
from .routers import missions as mission_routes
from .routers import riddles as riddle_routes
from .routers import story as story_routes
from .routers import hunt as hunt_routes
from .routers import kikoja as kikoja_routes
from .routers import season as season_routes
from .routers import shop as shop_routes
from .services import ratelimit, runtime_stats
from .services.ratelimit import RateLimitMiddleware, RateLimited


@asynccontextmanager
async def lifespan(app: FastAPI):
    s = get_settings()
    s.check_production()
    content.all_cases()  # fail fast if a case file is broken
    riddles.all_riddles()
    content.weekly_cases()
    if s.auto_create_tables:
        await db.create_tables()
    async def weekly_prizes():
        while True:
            try:
                async with db.SessionLocal() as ses:
                    if weekboard.leagues_on():  # the league snapshot of a new week is taken at its start, once
                        await weekboard.ensure_snapshot(ses, gameclock.week_of(content.now_local()))
                    await rewards.settle_last_week(ses)
                    await rewards.settle_daily_draws(ses)
                    await cheatreport.store_weekly(ses)
            except Exception:
                log.exception("weekly job failed")
            await asyncio.sleep(300)

    task = asyncio.create_task(weekly_prizes())
    rl_task = asyncio.create_task(ratelimit.cleanup_loop())
    meter_task = asyncio.create_task(runtime_stats.sampler())
    yield
    task.cancel()
    rl_task.cancel()
    meter_task.cancel()
    await db.engine.dispose()


async def _validation_with_depth_log(request, exc: RequestValidationError):
    """Same answer as FastAPI's own 422, plus one line when a tick or accusation is refused before it reaches the route
    (the depth report would be lost silently). Only the field names are logged, never values (3 Dec 2026)."""
    try:
        path = request.url.path
        if path.endswith("/tick") or path.endswith("/accuse"):
            where = sorted({".".join(str(x) for x in e.get("loc", ())[1:3]) for e in exc.errors()})[:5]
            logging.getLogger("cases").info("depth_report refused kind=%s status=422 fields=%s",
                                            path.rsplit("/", 1)[-1], ",".join(where))
    except Exception:  # noqa: BLE001
        pass
    return await request_validation_exception_handler(request, exc)


def create_app() -> FastAPI:
    s = get_settings()
    app = FastAPI(title="The Case API", version=VERSION, lifespan=lifespan,
                  # Swagger, ReDoc and the schema are for development only (2 Dec 2026): ENV=prod closes all three
                  docs_url=None if s.env == "prod" else "/docs", redoc_url=None if s.env == "prod" else "/redoc",
                  openapi_url=None if s.env == "prod" else "/openapi.json")
    app.add_middleware(RateLimitMiddleware)
    app.add_exception_handler(RateLimited, lambda request, exc: ratelimit.rate_limited_response(exc))
    app.add_exception_handler(RequestValidationError, _validation_with_depth_log)
    app.add_middleware(CORSMiddleware, allow_origins=[o.strip() for o in s.cors_origins.split(",")],
                       allow_methods=["*"], allow_headers=["*"])
    app.add_middleware(runtime_stats.StatsMiddleware)  # outermost: counts every request and 5xx
    for r in (analytics.router, meta.router, pages.router, site.router, auth.router, phone.router, profile.router, cases.router, leaderboard.router,
              purchases.router, riddle_routes.router, mission_routes.router, achievement_routes.router, avatar_routes.router, story_routes.router, hunt_routes.router, kikoja_routes.router, tool_routes.router, tool_routes.kit_router, shop_routes.router, friend_routes.router, season_routes.router, album_routes.router, guess_routes.router, comments.router, comments.admin_router, inbox.router, admin.router, admin_ui.page_router, admin_ui.router):
        app.include_router(r)
    return app


app = create_app()

