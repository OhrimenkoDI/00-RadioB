import datetime
from decimal import Decimal

from sqlalchemy import (
    BigInteger,
    Boolean,
    DateTime,
    ForeignKey,
    Integer,
    Numeric,
    String,
    Text,
    CheckConstraint,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class User(Base):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    username: Mapped[str] = mapped_column(String(50), unique=True, nullable=False)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    full_name: Mapped[str] = mapped_column(String(150), default="")
    is_admin: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime.datetime] = mapped_column(
        DateTime(timezone=True), default=datetime.datetime.utcnow
    )


class Component(Base):
    __tablename__ = "components"
    __table_args__ = (
        CheckConstraint("quantity >= 0", name="ck_components_quantity_nonnegative"),
        CheckConstraint("length(trim(nomin)) > 0", name="ck_components_nomin_nonempty"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    legacy_id: Mapped[int | None] = mapped_column(Integer, nullable=True, unique=True)
    version_id: Mapped[int] = mapped_column(Integer, nullable=False, default=1, server_default="1")
    type: Mapped[str] = mapped_column(String(50), default="", index=True)
    nomin: Mapped[str] = mapped_column(String(100), default="", index=True)
    value: Mapped[Decimal | None] = mapped_column(Numeric(14, 4), nullable=True)
    case_type: Mapped[str] = mapped_column(String(50), default="")
    quantity: Mapped[int] = mapped_column(Integer, default=0)
    cell: Mapped[str] = mapped_column(String(20), default="", index=True)
    description: Mapped[str] = mapped_column(Text, default="")

    created_at: Mapped[datetime.datetime] = mapped_column(
        DateTime(timezone=True), default=datetime.datetime.utcnow
    )
    updated_at: Mapped[datetime.datetime] = mapped_column(
        DateTime(timezone=True),
        default=datetime.datetime.utcnow,
        onupdate=datetime.datetime.utcnow,
    )
    created_by_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id"), nullable=True
    )
    updated_by_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id"), nullable=True
    )

    documents: Mapped[list["Document"]] = relationship(
        back_populates="component", cascade="all, delete-orphan"
    )
    images: Mapped[list["ComponentImage"]] = relationship(
        back_populates="component", cascade="all, delete-orphan"
    )
    stock_balances: Mapped[list["StockBalance"]] = relationship(
        back_populates="component", cascade="all, delete-orphan"
    )
    inventory_movements: Mapped[list["InventoryMovement"]] = relationship(
        back_populates="component", cascade="all, delete-orphan"
    )

    __mapper_args__ = {"version_id_col": version_id}


class Document(Base):
    __tablename__ = "documents"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    legacy_id: Mapped[int | None] = mapped_column(Integer, nullable=True, unique=True)
    component_id: Mapped[int] = mapped_column(
        ForeignKey("components.id", ondelete="CASCADE"), nullable=False, index=True
    )
    title: Mapped[str] = mapped_column(String(150), default="")
    comment: Mapped[str] = mapped_column(Text, default="")
    original_filename: Mapped[str] = mapped_column(String(255), default="")
    stored_path: Mapped[str] = mapped_column(String(255), nullable=False)
    content_type: Mapped[str] = mapped_column(String(100), default="")
    size_bytes: Mapped[int] = mapped_column(BigInteger, default=0)

    created_at: Mapped[datetime.datetime] = mapped_column(
        DateTime(timezone=True), default=datetime.datetime.utcnow
    )
    created_by_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id"), nullable=True
    )

    component: Mapped["Component"] = relationship(back_populates="documents")


class ImageAsset(Base):
    __tablename__ = "image_assets"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    original_filename: Mapped[str] = mapped_column(String(255), default="")
    stored_path: Mapped[str] = mapped_column(String(255), nullable=False, unique=True)
    content_type: Mapped[str] = mapped_column(String(100), nullable=False)
    size_bytes: Mapped[int] = mapped_column(BigInteger, nullable=False)
    created_at: Mapped[datetime.datetime] = mapped_column(
        DateTime(timezone=True), default=datetime.datetime.utcnow
    )
    created_by_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)


class ComponentImage(Base):
    __tablename__ = "component_images"
    __table_args__ = (
        UniqueConstraint("component_id", "position", name="uq_component_images_position"),
        CheckConstraint("position BETWEEN 1 AND 4", name="ck_component_images_position"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    component_id: Mapped[int] = mapped_column(
        ForeignKey("components.id", ondelete="CASCADE"), nullable=False, index=True
    )
    image_asset_id: Mapped[int] = mapped_column(
        ForeignKey("image_assets.id", ondelete="CASCADE"), nullable=False, unique=True
    )
    position: Mapped[int] = mapped_column(Integer, nullable=False)

    component: Mapped["Component"] = relationship(back_populates="images")
    asset: Mapped["ImageAsset"] = relationship(cascade="all, delete")


class StorageLocation(Base):
    __tablename__ = "storage_locations"
    __table_args__ = (
        UniqueConstraint("parent_id", "kind", "name", name="uq_storage_location_sibling"),
        CheckConstraint(
            "kind IN ('warehouse', 'rack', 'box', 'zone')",
            name="ck_storage_locations_kind",
        ),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    parent_id: Mapped[int | None] = mapped_column(
        ForeignKey("storage_locations.id", ondelete="RESTRICT"), nullable=True, index=True
    )
    kind: Mapped[str] = mapped_column(String(20), nullable=False, index=True)
    name: Mapped[str] = mapped_column(String(150), nullable=False)
    description: Mapped[str] = mapped_column(Text, default="")
    image_asset_id: Mapped[int | None] = mapped_column(
        ForeignKey("image_assets.id", ondelete="SET NULL"), nullable=True, unique=True
    )
    version_id: Mapped[int] = mapped_column(Integer, nullable=False, default=1, server_default="1")
    created_at: Mapped[datetime.datetime] = mapped_column(
        DateTime(timezone=True), default=datetime.datetime.utcnow
    )
    updated_at: Mapped[datetime.datetime] = mapped_column(
        DateTime(timezone=True), default=datetime.datetime.utcnow, onupdate=datetime.datetime.utcnow
    )
    created_by_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)
    updated_by_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)

    parent: Mapped["StorageLocation | None"] = relationship(
        remote_side="StorageLocation.id", back_populates="children"
    )
    children: Mapped[list["StorageLocation"]] = relationship(back_populates="parent")
    image_asset: Mapped["ImageAsset | None"] = relationship()

    __mapper_args__ = {"version_id_col": version_id}


class StockBalance(Base):
    __tablename__ = "stock_balances"
    __table_args__ = (
        UniqueConstraint("component_id", "location_id", name="uq_stock_balance_location"),
        CheckConstraint("quantity >= 0", name="ck_stock_balances_nonnegative"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    component_id: Mapped[int] = mapped_column(
        ForeignKey("components.id", ondelete="CASCADE"), nullable=False, index=True
    )
    location_id: Mapped[int] = mapped_column(
        ForeignKey("storage_locations.id", ondelete="RESTRICT"), nullable=False, index=True
    )
    quantity: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    component: Mapped["Component"] = relationship(back_populates="stock_balances")
    location: Mapped["StorageLocation"] = relationship()


class InventoryMovement(Base):
    __tablename__ = "inventory_movements"
    __table_args__ = (
        CheckConstraint("quantity > 0", name="ck_inventory_movements_positive"),
        CheckConstraint(
            "movement_type IN ('receipt', 'issue', 'move', 'adjustment')",
            name="ck_inventory_movements_type",
        ),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    component_id: Mapped[int] = mapped_column(
        ForeignKey("components.id", ondelete="CASCADE"), nullable=False, index=True
    )
    movement_type: Mapped[str] = mapped_column(String(20), nullable=False, index=True)
    source_location_id: Mapped[int | None] = mapped_column(
        ForeignKey("storage_locations.id", ondelete="RESTRICT"), nullable=True, index=True
    )
    destination_location_id: Mapped[int | None] = mapped_column(
        ForeignKey("storage_locations.id", ondelete="RESTRICT"), nullable=True, index=True
    )
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    note: Mapped[str] = mapped_column(Text, default="")
    created_at: Mapped[datetime.datetime] = mapped_column(
        DateTime(timezone=True), default=datetime.datetime.utcnow
    )
    created_by_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)

    component: Mapped["Component"] = relationship(back_populates="inventory_movements")
    source_location: Mapped["StorageLocation | None"] = relationship(
        foreign_keys=[source_location_id]
    )
    destination_location: Mapped["StorageLocation | None"] = relationship(
        foreign_keys=[destination_location_id]
    )
