from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session
from sqlalchemy.orm.exc import StaleDataError

from app.database import get_db
from app.models import InventoryMovement, StockBalance, StorageLocation, User
from app.schemas import StorageLocationIn, StorageLocationOut, StorageLocationUpdate
from app.security import get_current_user, require_admin, verify_csrf


router = APIRouter(prefix="/api/storage-locations", tags=["storage"])

PARENT_KIND = {
    "warehouse": None,
    "rack": "warehouse",
    "box": "rack",
    "zone": "box",
}


def _validate_parent(
    db: Session,
    kind: str,
    parent_id: int | None,
    current_id: int | None = None,
) -> StorageLocation | None:
    expected = PARENT_KIND[kind]
    if expected is None:
        if parent_id is not None:
            raise HTTPException(status_code=422, detail="Склад не может иметь родительское место")
        return None
    if parent_id is None:
        raise HTTPException(status_code=422, detail=f"Для объекта типа «{kind}» требуется родитель")
    parent = db.get(StorageLocation, parent_id)
    if not parent:
        raise HTTPException(status_code=422, detail="Родительское место не найдено")
    if parent.kind != expected:
        raise HTTPException(
            status_code=422,
            detail=f"Объект типа «{kind}» должен находиться внутри «{expected}»",
        )
    if current_id is not None and parent.id == current_id:
        raise HTTPException(status_code=422, detail="Место не может содержать само себя")
    return parent


def location_path(location: StorageLocation | None) -> str | None:
    if location is None:
        return None
    names: list[str] = []
    current = location
    seen: set[int] = set()
    while current is not None and current.id not in seen:
        seen.add(current.id)
        names.append(current.name)
        current = current.parent
    return " / ".join(reversed(names))


def _out(location: StorageLocation) -> dict:
    path = location_path(location) or location.name
    return {
        "id": location.id,
        "parent_id": location.parent_id,
        "kind": location.kind,
        "name": location.name,
        "description": location.description,
        "version_id": location.version_id,
        "image_asset_id": location.image_asset_id,
        "path": path,
        "depth": path.count(" / "),
    }


@router.get("", response_model=list[StorageLocationOut])
def list_locations(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    locations = db.query(StorageLocation).order_by(StorageLocation.kind, StorageLocation.name).all()
    return sorted((_out(item) for item in locations), key=lambda item: item["path"].casefold())


@router.post("", response_model=StorageLocationOut)
def create_location(
    payload: StorageLocationIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    _validate_parent(db, payload.kind, payload.parent_id)
    location = StorageLocation(
        **payload.model_dump(),
        created_by_id=user.id,
        updated_by_id=user.id,
    )
    db.add(location)
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status_code=409, detail="Такое место уже существует") from exc
    return _out(location)


@router.put("/{location_id}", response_model=StorageLocationOut)
def update_location(
    location_id: int,
    payload: StorageLocationUpdate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    location = db.get(StorageLocation, location_id)
    if not location:
        raise HTTPException(status_code=404, detail="Место хранения не найдено")
    if payload.version_id != location.version_id:
        raise HTTPException(status_code=409, detail="Место уже изменено другим пользователем")
    if payload.kind != location.kind and location.children:
        raise HTTPException(status_code=409, detail="Нельзя менять тип места, пока внутри есть объекты")
    _validate_parent(db, payload.kind, payload.parent_id, location_id)
    for field, value in payload.model_dump(exclude={"version_id"}).items():
        setattr(location, field, value)
    location.updated_by_id = user.id
    try:
        db.commit()
    except StaleDataError as exc:
        db.rollback()
        raise HTTPException(status_code=409, detail="Место уже изменено другим пользователем") from exc
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status_code=409, detail="Такое место уже существует") from exc
    return _out(location)


@router.delete("/{location_id}")
def delete_location(
    location_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(require_admin),
    csrf: None = Depends(verify_csrf),
):
    location = db.get(StorageLocation, location_id)
    if not location:
        raise HTTPException(status_code=404, detail="Место хранения не найдено")
    used = (
        db.query(StorageLocation).filter(StorageLocation.parent_id == location_id).first()
        or db.query(StockBalance).filter(StockBalance.location_id == location_id).first()
        or db.query(InventoryMovement)
        .filter(
            (InventoryMovement.source_location_id == location_id)
            | (InventoryMovement.destination_location_id == location_id)
        )
        .first()
    )
    if used:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Место нельзя удалить: оно содержит объекты, остатки или историю операций",
        )
    db.delete(location)
    db.commit()
    return {"ok": True}
