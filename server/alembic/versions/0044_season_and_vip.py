"""season_progress (points of the season pass) and players.vip_full_until, 2 Dec 2026. Whoever is VIP when this runs keeps
the whole archive until his bought time ends. Additive; skips what exists. Same on SQLite and PostgreSQL.

Revision ID: 0044
Revises: 0043
Create Date: 2026-12-02
"""
from datetime import datetime, timezone

import sqlalchemy as sa
from alembic import op

revision = "0044"
down_revision = "0043"
branch_labels = None
depends_on = None


def upgrade() -> None:
    insp = sa.inspect(op.get_bind())
    if "season_progress" not in insp.get_table_names():
        op.create_table(
            "season_progress",
            sa.Column("player_id", sa.String(32), sa.ForeignKey("players.id", ondelete="CASCADE"), primary_key=True),
            sa.Column("season", sa.String(16), primary_key=True),
            sa.Column("points", sa.Integer(), nullable=False, server_default="0"),
            sa.Column("updated_at", sa.DateTime(), nullable=False),
        )
    if "vip_full_until" not in {c["name"] for c in insp.get_columns("players")}:
        op.add_column("players", sa.Column("vip_full_until", sa.DateTime(), nullable=True))
        now = datetime.now(timezone.utc).replace(tzinfo=None)
        op.execute(sa.text("UPDATE players SET vip_full_until = vip_until WHERE vip_until > :now").bindparams(
            sa.bindparam("now", now, type_=sa.DateTime())))


def downgrade() -> None:
    op.drop_column("players", "vip_full_until")
    op.drop_table("season_progress")
