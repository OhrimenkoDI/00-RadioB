"""initial schema

Revision ID: 0001
Revises:
Create Date: 2026-08-18

"""
from alembic import op
import sqlalchemy as sa

revision = "0001"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "users",
        sa.Column("id", sa.Integer, primary_key=True),
        sa.Column("username", sa.String(50), nullable=False, unique=True),
        sa.Column("password_hash", sa.String(255), nullable=False),
        sa.Column("full_name", sa.String(150), server_default=""),
        sa.Column("is_admin", sa.Boolean, server_default=sa.false()),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )

    op.create_table(
        "components",
        sa.Column("id", sa.Integer, primary_key=True),
        sa.Column("type", sa.String(50), server_default=""),
        sa.Column("nomin", sa.String(100), server_default=""),
        sa.Column("value", sa.Numeric(14, 4), nullable=True),
        sa.Column("case_type", sa.String(50), server_default=""),
        sa.Column("quantity", sa.Integer, server_default="0"),
        sa.Column("cell", sa.String(20), server_default=""),
        sa.Column("description", sa.Text, server_default=""),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("created_by_id", sa.Integer, sa.ForeignKey("users.id"), nullable=True),
        sa.Column("updated_by_id", sa.Integer, sa.ForeignKey("users.id"), nullable=True),
    )
    op.create_index("ix_components_type", "components", ["type"])
    op.create_index("ix_components_nomin", "components", ["nomin"])
    op.create_index("ix_components_cell", "components", ["cell"])

    op.create_table(
        "documents",
        sa.Column("id", sa.Integer, primary_key=True),
        sa.Column(
            "component_id",
            sa.Integer,
            sa.ForeignKey("components.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("title", sa.String(150), server_default=""),
        sa.Column("comment", sa.Text, server_default=""),
        sa.Column("original_filename", sa.String(255), server_default=""),
        sa.Column("stored_path", sa.String(255), nullable=False),
        sa.Column("content_type", sa.String(100), server_default=""),
        sa.Column("size_bytes", sa.BigInteger, server_default="0"),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("created_by_id", sa.Integer, sa.ForeignKey("users.id"), nullable=True),
    )
    op.create_index("ix_documents_component_id", "documents", ["component_id"])


def downgrade() -> None:
    op.drop_index("ix_documents_component_id", table_name="documents")
    op.drop_table("documents")
    op.drop_index("ix_components_cell", table_name="components")
    op.drop_index("ix_components_nomin", table_name="components")
    op.drop_index("ix_components_type", table_name="components")
    op.drop_table("components")
    op.drop_table("users")
