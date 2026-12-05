"""friend_links, gifts and case_progress.gifted (boards 8-11, 5 Dec 2026). Additive; skips what exists. Same on SQLite and
PostgreSQL.

Revision ID: 0045
Revises: 0044
Create Date: 2026-12-05
"""
import sqlalchemy as sa
from alembic import op

revision = "0045"
down_revision = "0044"
branch_labels = None
depends_on = None


def upgrade() -> None:
    insp = sa.inspect(op.get_bind())
    tables = insp.get_table_names()
    if "friend_links" not in tables:
        op.create_table(
            "friend_links",
            sa.Column("player_id", sa.String(32), sa.ForeignKey("players.id", ondelete="CASCADE"), primary_key=True),
            sa.Column("friend_id", sa.String(32), sa.ForeignKey("players.id", ondelete="CASCADE"), primary_key=True),
            sa.Column("accepted", sa.Boolean(), nullable=False, server_default=sa.false()),
            sa.Column("created_at", sa.DateTime(), nullable=False),
        )
        op.create_index("ix_friend_links_friend", "friend_links", ["friend_id", "accepted"])
    if "gifts" not in tables:
        op.create_table(
            "gifts",
            sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
            sa.Column("player_id", sa.String(32), sa.ForeignKey("players.id", ondelete="CASCADE"), nullable=False),
            sa.Column("case_id", sa.String(16), nullable=False),
            sa.Column("code", sa.String(12), nullable=False),
            sa.Column("request_id", sa.String(24), nullable=False),
            sa.Column("price", sa.Integer(), nullable=False),
            sa.Column("redeemed_by", sa.String(32), nullable=True),
            sa.Column("redeemed_at", sa.DateTime(), nullable=True),
            sa.Column("created_at", sa.DateTime(), nullable=False),
            sa.UniqueConstraint("code", name="uq_gift_code"),
            sa.UniqueConstraint("player_id", "request_id", name="uq_gift_request"),
        )
        op.create_index("ix_gifts_sender", "gifts", ["player_id", "created_at"])
        op.create_index("ix_gifts_receiver", "gifts", ["redeemed_by", "redeemed_at"])
    if "gifted" not in {c["name"] for c in insp.get_columns("case_progress")}:
        op.add_column("case_progress", sa.Column("gifted", sa.Boolean(), nullable=False, server_default=sa.false()))


def downgrade() -> None:
    op.drop_column("case_progress", "gifted")
    op.drop_table("gifts")
    op.drop_table("friend_links")
