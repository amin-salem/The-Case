"""kikoja_runs.free_who_used (the first wrong «who» of a run is free), xp and xp_day (experience once per detective and day, the
unique index is the last guard). Additive; skips what exists. Same on SQLite and PostgreSQL (NULLs never collide).

Revision ID: 0046
Revises: 0045
Create Date: 2026-12-07
"""
import sqlalchemy as sa
from alembic import op

revision = "0046"
down_revision = "0045"
branch_labels = None
depends_on = None


def upgrade() -> None:
    insp = sa.inspect(op.get_bind())
    cols = {c["name"] for c in insp.get_columns("kikoja_runs")}
    if "free_who_used" not in cols:
        op.add_column("kikoja_runs", sa.Column("free_who_used", sa.Boolean(), nullable=False, server_default=sa.false()))
    if "xp" not in cols:
        op.add_column("kikoja_runs", sa.Column("xp", sa.Integer(), nullable=False, server_default="0"))
    if "xp_day" not in cols:
        op.add_column("kikoja_runs", sa.Column("xp_day", sa.String(10), nullable=True))
    if "uq_kikoja_xp_day" not in {i["name"] for i in insp.get_indexes("kikoja_runs")}:
        op.create_index("uq_kikoja_xp_day", "kikoja_runs", ["player_id", "xp_day"], unique=True)


def downgrade() -> None:
    op.drop_index("uq_kikoja_xp_day", table_name="kikoja_runs")
    for c in ("xp_day", "xp", "free_who_used"):
        op.drop_column("kikoja_runs", c)
