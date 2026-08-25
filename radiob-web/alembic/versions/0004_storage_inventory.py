"""Add standard storage hierarchy, stock ledger and images.

Revision ID: 0004
Revises: 0003
"""

from alembic import op
import sqlalchemy as sa


revision = "0004"
down_revision = "0003"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "image_assets",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("original_filename", sa.String(255), nullable=False, server_default=""),
        sa.Column("stored_path", sa.String(255), nullable=False, unique=True),
        sa.Column("content_type", sa.String(100), nullable=False),
        sa.Column("size_bytes", sa.BigInteger(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("created_by_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=True),
    )

    op.create_table(
        "storage_locations",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column(
            "parent_id",
            sa.Integer(),
            sa.ForeignKey("storage_locations.id", ondelete="RESTRICT"),
            nullable=True,
        ),
        sa.Column("kind", sa.String(20), nullable=False),
        sa.Column("name", sa.String(150), nullable=False),
        sa.Column("description", sa.Text(), nullable=False, server_default=""),
        sa.Column(
            "image_asset_id",
            sa.Integer(),
            sa.ForeignKey("image_assets.id", ondelete="SET NULL"),
            nullable=True,
            unique=True,
        ),
        sa.Column("version_id", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("created_by_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=True),
        sa.Column("updated_by_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=True),
        sa.CheckConstraint(
            "kind IN ('warehouse', 'rack', 'box', 'zone')",
            name="ck_storage_locations_kind",
        ),
        sa.UniqueConstraint("parent_id", "kind", "name", name="uq_storage_location_sibling"),
    )
    op.create_index("ix_storage_locations_parent_id", "storage_locations", ["parent_id"])
    op.create_index("ix_storage_locations_kind", "storage_locations", ["kind"])

    op.create_table(
        "component_images",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column(
            "component_id",
            sa.Integer(),
            sa.ForeignKey("components.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "image_asset_id",
            sa.Integer(),
            sa.ForeignKey("image_assets.id", ondelete="CASCADE"),
            nullable=False,
            unique=True,
        ),
        sa.Column("position", sa.Integer(), nullable=False),
        sa.CheckConstraint("position BETWEEN 1 AND 4", name="ck_component_images_position"),
        sa.UniqueConstraint("component_id", "position", name="uq_component_images_position"),
    )
    op.create_index("ix_component_images_component_id", "component_images", ["component_id"])

    op.create_table(
        "stock_balances",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column(
            "component_id",
            sa.Integer(),
            sa.ForeignKey("components.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "location_id",
            sa.Integer(),
            sa.ForeignKey("storage_locations.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("quantity", sa.Integer(), nullable=False, server_default="0"),
        sa.CheckConstraint("quantity >= 0", name="ck_stock_balances_nonnegative"),
        sa.UniqueConstraint("component_id", "location_id", name="uq_stock_balance_location"),
    )
    op.create_index("ix_stock_balances_component_id", "stock_balances", ["component_id"])
    op.create_index("ix_stock_balances_location_id", "stock_balances", ["location_id"])

    op.create_table(
        "inventory_movements",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column(
            "component_id",
            sa.Integer(),
            sa.ForeignKey("components.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("movement_type", sa.String(20), nullable=False),
        sa.Column(
            "source_location_id",
            sa.Integer(),
            sa.ForeignKey("storage_locations.id", ondelete="RESTRICT"),
            nullable=True,
        ),
        sa.Column(
            "destination_location_id",
            sa.Integer(),
            sa.ForeignKey("storage_locations.id", ondelete="RESTRICT"),
            nullable=True,
        ),
        sa.Column("quantity", sa.Integer(), nullable=False),
        sa.Column("note", sa.Text(), nullable=False, server_default=""),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("created_by_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=True),
        sa.CheckConstraint("quantity > 0", name="ck_inventory_movements_positive"),
        sa.CheckConstraint(
            "movement_type IN ('receipt', 'issue', 'move', 'adjustment')",
            name="ck_inventory_movements_type",
        ),
    )
    op.create_index("ix_inventory_movements_component_id", "inventory_movements", ["component_id"])
    op.create_index("ix_inventory_movements_movement_type", "inventory_movements", ["movement_type"])
    op.create_index("ix_inventory_movements_source_location_id", "inventory_movements", ["source_location_id"])
    op.create_index(
        "ix_inventory_movements_destination_location_id",
        "inventory_movements",
        ["destination_location_id"],
    )

    # Preserve the existing RadioB cell/quantity data as an initial hierarchy and ledger.
    op.execute(
        """
        INSERT INTO storage_locations (kind, name, description)
        SELECT 'warehouse', 'Импортированные данные',
               'Автоматически создано из существующих полей ячейка/количество'
        WHERE EXISTS (SELECT 1 FROM components)
        """
    )
    op.execute(
        """
        INSERT INTO storage_locations (parent_id, kind, name, description)
        SELECT id, 'rack', 'Без стеллажа', 'Исходное размещение RadioB'
        FROM storage_locations
        WHERE kind = 'warehouse' AND name = 'Импортированные данные'
        """
    )
    op.execute(
        """
        INSERT INTO storage_locations (parent_id, kind, name, description)
        SELECT rack.id, 'box', source.cell_name, 'Создано из старого поля «Ячейка»'
        FROM (
            SELECT DISTINCT CASE
                WHEN trim(cell) = '' THEN 'Без места'
                ELSE left(trim(cell), 150)
            END AS cell_name
            FROM components
            WHERE trim(cell) <> '' OR quantity > 0
        ) AS source
        CROSS JOIN storage_locations AS rack
        WHERE rack.kind = 'rack' AND rack.name = 'Без стеллажа'
        """
    )
    op.execute(
        """
        INSERT INTO stock_balances (component_id, location_id, quantity)
        SELECT component.id, location.id, component.quantity
        FROM components AS component
        JOIN storage_locations AS location
          ON location.kind = 'box'
         AND location.name = CASE
             WHEN trim(component.cell) = '' THEN 'Без места'
             ELSE left(trim(component.cell), 150)
         END
        WHERE component.quantity > 0
        """
    )
    op.execute(
        """
        INSERT INTO inventory_movements
            (component_id, movement_type, destination_location_id, quantity, note)
        SELECT component_id, 'adjustment', location_id, quantity,
               'Начальный остаток, перенесённый из RadioB'
        FROM stock_balances
        WHERE quantity > 0
        """
    )


def downgrade() -> None:
    op.drop_table("inventory_movements")
    op.drop_table("stock_balances")
    op.drop_table("component_images")
    op.drop_table("storage_locations")
    op.drop_table("image_assets")
