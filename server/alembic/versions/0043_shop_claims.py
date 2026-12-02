"""shop_claims: once-only things of the shop (daily offer of a day, season pass, first VIP month, first-purchase ×2),
2 Dec 2026. Additive; skipped when the table exists (a database created by create_all). Same on SQLite and PostgreSQL.

Revision ID: 0043
Revises: 0042
Create Date: 2026-12-02
"""
import sqlalchemy as sa
from alembic import op

revision = "0043"
down_revision = "0042"
branch_labels = None
depends_on = None


def upgrade() -> None:
    if "shop_claims" in sa.inspect(op.get_bind()).get_table_names():
        return
    op.create_table(
        "shop_claims",
        sa.Column("player_id", sa.String(32), sa.ForeignKey("players.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("key", sa.String(48), primary_key=True),
        sa.Column("data", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(), nullable=False),
    )


def downgrade() -> None:
    op.drop_table("shop_claims")
