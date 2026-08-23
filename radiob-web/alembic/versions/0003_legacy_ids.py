"""Add traceable Visual FoxPro identifiers.

Revision ID: 0003
Revises: 0002
"""

from alembic import op
import sqlalchemy as sa


revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("components", sa.Column("legacy_id", sa.Integer(), nullable=True))
    op.create_unique_constraint("uq_components_legacy_id", "components", ["legacy_id"])
    op.add_column("documents", sa.Column("legacy_id", sa.Integer(), nullable=True))
    op.create_unique_constraint("uq_documents_legacy_id", "documents", ["legacy_id"])


def downgrade() -> None:
    op.drop_constraint("uq_documents_legacy_id", "documents", type_="unique")
    op.drop_column("documents", "legacy_id")
    op.drop_constraint("uq_components_legacy_id", "components", type_="unique")
    op.drop_column("components", "legacy_id")
