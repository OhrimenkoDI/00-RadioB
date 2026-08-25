import logging
import shutil
import uuid

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import String, cast, or_
from sqlalchemy.orm.exc import StaleDataError
from sqlalchemy.orm import Session

from app.config import UPLOAD_DIR
from app.database import get_db
from app.models import Component, ComponentImage, User
from app.schemas import ComponentIn, ComponentOut, ComponentUpdate
from app.security import get_current_user, require_admin, verify_csrf

router = APIRouter(prefix="/api/components", tags=["components"])
logger = logging.getLogger(__name__)


def _contains_pattern(value: str) -> str:
    escaped = value.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
    return f"%{escaped}%"


@router.get("", response_model=list[ComponentOut])
def list_components(
    q: str = "",
    cell: str = "",
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    query = db.query(Component)
    if q:
        like = _contains_pattern(q)
        query = query.filter(
            or_(
                Component.nomin.ilike(like, escape="\\"),
                Component.type.ilike(like, escape="\\"),
                Component.case_type.ilike(like, escape="\\"),
                Component.description.ilike(like, escape="\\"),
                cast(Component.value, String).ilike(like, escape="\\"),
            )
        )
    if cell:
        query = query.filter(Component.cell.ilike(_contains_pattern(cell), escape="\\"))
    return query.order_by(Component.value.asc().nulls_last(), Component.nomin).all()


@router.get("/{component_id}", response_model=ComponentOut)
def get_component(
    component_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    component = db.get(Component, component_id)
    if not component:
        raise HTTPException(status_code=404, detail="Компонент не найден")
    return component


@router.post("", response_model=ComponentOut)
def create_component(
    payload: ComponentIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    if payload.quantity != 0 or payload.cell:
        raise HTTPException(
            status_code=422,
            detail="Начальный остаток добавляется складской операцией после создания компонента",
        )
    component = Component(**payload.model_dump(), created_by_id=user.id, updated_by_id=user.id)
    db.add(component)
    try:
        db.commit()
    except Exception:
        db.rollback()
        raise
    return component


@router.put("/{component_id}", response_model=ComponentOut)
def update_component(
    component_id: int,
    payload: ComponentUpdate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    component = db.get(Component, component_id)
    if not component:
        raise HTTPException(status_code=404, detail="Компонент не найден")
    if payload.version_id != component.version_id:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Компонент уже изменён другим пользователем")
    if payload.quantity != component.quantity or payload.cell != component.cell:
        raise HTTPException(
            status_code=422,
            detail="Количество и место изменяются только складскими операциями",
        )
    for field, value in payload.model_dump(exclude={"version_id"}).items():
        setattr(component, field, value)
    component.updated_by_id = user.id
    try:
        db.commit()
    except StaleDataError as exc:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Компонент уже изменён другим пользователем") from exc
    return component


@router.delete("/{component_id}")
def delete_component(
    component_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(require_admin),
    csrf: None = Depends(verify_csrf),
):
    component = db.get(Component, component_id)
    if not component:
        raise HTTPException(status_code=404, detail="Компонент не найден")
    component_dir = UPLOAD_DIR / str(component_id)
    image_paths = [
        UPLOAD_DIR / row.asset.stored_path
        for row in db.query(ComponentImage).filter(ComponentImage.component_id == component_id).all()
    ]
    trash_dir = UPLOAD_DIR / ".trash" / f"component-{component_id}-{uuid.uuid4().hex}"
    quarantined = False
    if component_dir.exists():
        trash_dir.parent.mkdir(parents=True, exist_ok=True)
        component_dir.replace(trash_dir)
        quarantined = True
    try:
        db.delete(component)
        db.commit()
    except Exception:
        db.rollback()
        if quarantined and trash_dir.exists():
            trash_dir.replace(component_dir)
        raise
    if quarantined:
        try:
            shutil.rmtree(trash_dir)
        except OSError:
            logger.exception("Не удалось очистить карантин удалённого компонента %s", component_id)
    for image_path in image_paths:
        try:
            image_path.unlink(missing_ok=True)
        except OSError:
            logger.exception("Не удалось удалить изображение компонента %s", component_id)
    return {"ok": True}
