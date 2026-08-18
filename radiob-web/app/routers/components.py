from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import or_
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Component, User
from app.schemas import ComponentIn, ComponentOut
from app.security import get_current_user

router = APIRouter(prefix="/api/components", tags=["components"])


@router.get("", response_model=list[ComponentOut])
def list_components(
    q: str = "",
    cell: str = "",
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    query = db.query(Component)
    if q:
        like = f"%{q}%"
        query = query.filter(
            or_(
                Component.nomin.ilike(like),
                Component.type.ilike(like),
                Component.case_type.ilike(like),
                Component.description.ilike(like),
            )
        )
    if cell:
        query = query.filter(Component.cell.ilike(f"{cell}%"))
    return query.order_by(Component.nomin).all()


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
):
    component = Component(**payload.model_dump(), created_by_id=user.id, updated_by_id=user.id)
    db.add(component)
    db.commit()
    db.refresh(component)
    return component


@router.put("/{component_id}", response_model=ComponentOut)
def update_component(
    component_id: int,
    payload: ComponentIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    component = db.get(Component, component_id)
    if not component:
        raise HTTPException(status_code=404, detail="Компонент не найден")
    for field, value in payload.model_dump().items():
        setattr(component, field, value)
    component.updated_by_id = user.id
    db.commit()
    db.refresh(component)
    return component


@router.delete("/{component_id}")
def delete_component(
    component_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    component = db.get(Component, component_id)
    if not component:
        raise HTTPException(status_code=404, detail="Компонент не найден")
    db.delete(component)
    db.commit()
    return {"ok": True}


@router.post("/{component_id}/copy", response_model=ComponentOut)
def copy_component(
    component_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    source = db.get(Component, component_id)
    if not source:
        raise HTTPException(status_code=404, detail="Компонент не найден")
    copy = Component(
        type=source.type,
        nomin=source.nomin,
        value=source.value,
        case_type=source.case_type,
        quantity=source.quantity,
        cell=source.cell,
        description=source.description,
        created_by_id=user.id,
        updated_by_id=user.id,
    )
    db.add(copy)
    db.commit()
    db.refresh(copy)
    return copy
