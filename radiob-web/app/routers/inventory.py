from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload

from app.database import get_db
from app.models import Component, InventoryMovement, StockBalance, StorageLocation, User
from app.routers.locations import location_path
from app.schemas import InventoryMovementIn, InventoryMovementOut, StockBalanceOut
from app.security import get_current_user, verify_csrf


router = APIRouter(prefix="/api", tags=["inventory"])


def _storage_location(db: Session, location_id: int | None, label: str) -> StorageLocation:
    location = db.get(StorageLocation, location_id) if location_id else None
    if not location:
        raise HTTPException(status_code=422, detail=f"{label} не найдено")
    if location.kind not in {"box", "zone"}:
        raise HTTPException(status_code=422, detail="Детали можно хранить только в коробке или зоне")
    return location


def _locked_balance(db: Session, component_id: int, location_id: int) -> StockBalance:
    balance = (
        db.query(StockBalance)
        .filter(
            StockBalance.component_id == component_id,
            StockBalance.location_id == location_id,
        )
        .with_for_update()
        .one_or_none()
    )
    if balance is None:
        balance = StockBalance(component_id=component_id, location_id=location_id, quantity=0)
        db.add(balance)
        db.flush()
    return balance


def _movement_out(movement: InventoryMovement) -> dict:
    return {
        "id": movement.id,
        "component_id": movement.component_id,
        "movement_type": movement.movement_type,
        "source_location_id": movement.source_location_id,
        "destination_location_id": movement.destination_location_id,
        "source_path": location_path(movement.source_location),
        "destination_path": location_path(movement.destination_location),
        "quantity": movement.quantity,
        "note": movement.note,
        "created_at": movement.created_at,
    }


@router.get("/components/{component_id}/stock", response_model=list[StockBalanceOut])
def component_stock(
    component_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    if not db.get(Component, component_id):
        raise HTTPException(status_code=404, detail="Компонент не найден")
    balances = (
        db.query(StockBalance)
        .options(joinedload(StockBalance.location).joinedload(StorageLocation.parent))
        .filter(StockBalance.component_id == component_id, StockBalance.quantity > 0)
        .all()
    )
    result = [
        {
            "component_id": item.component_id,
            "location_id": item.location_id,
            "location_path": location_path(item.location) or item.location.name,
            "quantity": item.quantity,
        }
        for item in balances
    ]
    return sorted(result, key=lambda item: item["location_path"].casefold())


@router.get(
    "/components/{component_id}/inventory-movements",
    response_model=list[InventoryMovementOut],
)
def component_movements(
    component_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    if not db.get(Component, component_id):
        raise HTTPException(status_code=404, detail="Компонент не найден")
    rows = (
        db.query(InventoryMovement)
        .options(
            joinedload(InventoryMovement.source_location),
            joinedload(InventoryMovement.destination_location),
        )
        .filter(InventoryMovement.component_id == component_id)
        .order_by(InventoryMovement.created_at.desc(), InventoryMovement.id.desc())
        .limit(100)
        .all()
    )
    return [_movement_out(row) for row in rows]


@router.post("/inventory-movements", response_model=InventoryMovementOut)
def create_movement(
    payload: InventoryMovementIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    component = db.get(Component, payload.component_id)
    if not component:
        raise HTTPException(status_code=404, detail="Компонент не найден")

    source = None
    destination = None
    if payload.movement_type == "receipt":
        if payload.source_location_id is not None or payload.destination_location_id is None:
            raise HTTPException(status_code=422, detail="Для прихода укажите только место назначения")
        destination = _storage_location(db, payload.destination_location_id, "Место назначения")
    elif payload.movement_type == "issue":
        if payload.source_location_id is None or payload.destination_location_id is not None:
            raise HTTPException(status_code=422, detail="Для расхода укажите только исходное место")
        source = _storage_location(db, payload.source_location_id, "Исходное место")
    else:
        if payload.source_location_id is None or payload.destination_location_id is None:
            raise HTTPException(status_code=422, detail="Для перемещения укажите оба места")
        if payload.source_location_id == payload.destination_location_id:
            raise HTTPException(status_code=422, detail="Исходное место и назначение должны отличаться")
        source = _storage_location(db, payload.source_location_id, "Исходное место")
        destination = _storage_location(db, payload.destination_location_id, "Место назначения")

    try:
        if source is not None:
            source_balance = _locked_balance(db, component.id, source.id)
            if source_balance.quantity < payload.quantity:
                raise HTTPException(status_code=409, detail="Недостаточный остаток в исходном месте")
            source_balance.quantity -= payload.quantity
        if destination is not None:
            destination_balance = _locked_balance(db, component.id, destination.id)
            destination_balance.quantity += payload.quantity

        movement = InventoryMovement(
            **payload.model_dump(),
            created_by_id=user.id,
        )
        db.add(movement)
        db.flush()

        positive = (
            db.query(StockBalance)
            .options(joinedload(StockBalance.location))
            .filter(StockBalance.component_id == component.id, StockBalance.quantity > 0)
            .all()
        )
        component.quantity = sum(item.quantity for item in positive)
        component.cell = positive[0].location.name[:20] if len(positive) == 1 else ("несколько" if positive else "")
        component.updated_by_id = user.id
        db.commit()
    except HTTPException:
        db.rollback()
        raise
    except Exception:
        db.rollback()
        raise

    movement.source_location = source
    movement.destination_location = destination
    return _movement_out(movement)
