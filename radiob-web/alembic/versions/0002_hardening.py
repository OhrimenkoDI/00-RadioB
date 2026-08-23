"""Harden constraints and add optimistic locking.

Revision ID: 0002
Revises: 0001
"""

from alembic import op
import sqlalchemy as sa


revision = "0002"
down_revision = "0001"
branch_labels = None
depends_on = None


def _set_not_null(table: str, column: str, column_type) -> None:
    op.alter_column(table, column, existing_type=column_type, nullable=False)


def upgrade() -> None:
    op.execute("UPDATE users SET full_name = '' WHERE full_name IS NULL")
    op.execute("UPDATE users SET is_admin = false WHERE is_admin IS NULL")
    op.execute("UPDATE users SET created_at = now() WHERE created_at IS NULL")

    op.execute("UPDATE components SET nomin = 'Без названия ' || id WHERE nomin IS NULL OR trim(nomin) = ''")
    op.execute("UPDATE components SET type = '' WHERE type IS NULL")
    op.execute("UPDATE components SET case_type = '' WHERE case_type IS NULL")
    op.execute("UPDATE components SET quantity = 0 WHERE quantity IS NULL OR quantity < 0")
    op.execute("UPDATE components SET cell = '' WHERE cell IS NULL")
    op.execute("UPDATE components SET description = '' WHERE description IS NULL")
    op.execute("UPDATE components SET created_at = now() WHERE created_at IS NULL")
    op.execute("UPDATE components SET updated_at = now() WHERE updated_at IS NULL")

    op.execute("UPDATE documents SET title = '' WHERE title IS NULL")
    op.execute("UPDATE documents SET comment = '' WHERE comment IS NULL")
    op.execute("UPDATE documents SET original_filename = '' WHERE original_filename IS NULL")
    op.execute("UPDATE documents SET content_type = 'application/octet-stream' WHERE content_type IS NULL")
    op.execute("UPDATE documents SET size_bytes = 0 WHERE size_bytes IS NULL OR size_bytes < 0")
    op.execute("UPDATE documents SET created_at = now() WHERE created_at IS NULL")

    _set_not_null("users", "full_name", sa.String(150))
    _set_not_null("users", "is_admin", sa.Boolean())
    _set_not_null("users", "created_at", sa.DateTime(timezone=True))

    for column, column_type in (
        ("type", sa.String(50)),
        ("nomin", sa.String(100)),
        ("case_type", sa.String(50)),
        ("quantity", sa.Integer()),
        ("cell", sa.String(20)),
        ("description", sa.Text()),
        ("created_at", sa.DateTime(timezone=True)),
        ("updated_at", sa.DateTime(timezone=True)),
    ):
        _set_not_null("components", column, column_type)

    for column, column_type in (
        ("title", sa.String(150)),
        ("comment", sa.Text()),
        ("original_filename", sa.String(255)),
        ("content_type", sa.String(100)),
        ("size_bytes", sa.BigInteger()),
        ("created_at", sa.DateTime(timezone=True)),
    ):
        _set_not_null("documents", column, column_type)

    op.add_column(
        "components",
        sa.Column("version_id", sa.Integer(), nullable=False, server_default="1"),
    )
    op.create_check_constraint("ck_components_quantity_nonnegative", "components", "quantity >= 0")
    op.create_check_constraint("ck_components_nomin_nonempty", "components", "length(trim(nomin)) > 0")


def downgrade() -> None:
    op.drop_constraint("ck_components_nomin_nonempty", "components", type_="check")
    op.drop_constraint("ck_components_quantity_nonnegative", "components", type_="check")
    op.drop_column("components", "version_id")

    for table, columns in (
        ("users", (("full_name", sa.String(150)), ("is_admin", sa.Boolean()), ("created_at", sa.DateTime(timezone=True)))),
        ("components", (("type", sa.String(50)), ("nomin", sa.String(100)), ("case_type", sa.String(50)), ("quantity", sa.Integer()), ("cell", sa.String(20)), ("description", sa.Text()), ("created_at", sa.DateTime(timezone=True)), ("updated_at", sa.DateTime(timezone=True)))),
        ("documents", (("title", sa.String(150)), ("comment", sa.Text()), ("original_filename", sa.String(255)), ("content_type", sa.String(100)), ("size_bytes", sa.BigInteger()), ("created_at", sa.DateTime(timezone=True)))),
    ):
        for column, column_type in columns:
            op.alter_column(table, column, existing_type=column_type, nullable=True)
