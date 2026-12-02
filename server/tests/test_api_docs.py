"""Swagger, ReDoc and the schema are closed in production and open in development."""
import httpx
import pytest

from app.config import get_settings
from app.main import create_app

PATHS = ("/docs", "/redoc", "/openapi.json", "/docs/oauth2-redirect")


async def statuses(monkeypatch, env):
    monkeypatch.setattr(get_settings(), "env", env)
    transport = httpx.ASGITransport(app=create_app())
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as c:
        return {p: (await c.get(p)).status_code for p in PATHS}


async def test_production_serves_no_api_docs(monkeypatch):
    assert await statuses(monkeypatch, "prod") == {p: 404 for p in PATHS}


async def test_development_keeps_them(monkeypatch):
    assert await statuses(monkeypatch, "dev") == {p: 200 for p in PATHS}
