from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Component, Document, User
from app.schemas import UserCreate, UserOut, UserUpdate
from app.security import hash_password, require_admin, verify_csrf


router = APIRouter(prefix="/api/admin/users", tags=["admin-users"])


def _commit(db: Session) -> None:
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Пользователь с таким логином уже существует") from exc
    except Exception:
        db.rollback()
        raise


def _lock_admins(db: Session) -> list[User]:
    return db.query(User).filter(User.is_admin.is_(True)).with_for_update().all()


@router.get("", response_model=list[UserOut])
def list_users(
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    return db.query(User).order_by(User.username).all()


@router.post("", response_model=UserOut, status_code=status.HTTP_201_CREATED)
def create_user(
    payload: UserCreate,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
    csrf: None = Depends(verify_csrf),
):
    user = User(
        username=payload.username,
        full_name=payload.full_name,
        is_admin=payload.is_admin,
        password_hash=hash_password(payload.password),
    )
    db.add(user)
    _commit(db)
    return user


@router.put("/{user_id}", response_model=UserOut)
def update_user(
    user_id: int,
    payload: UserUpdate,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
    csrf: None = Depends(verify_csrf),
):
    user = db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")

    if user.id == admin.id and not payload.is_admin:
        raise HTTPException(status_code=409, detail="Нельзя снять права администратора у собственной учётной записи")
    if user.is_admin and not payload.is_admin:
        admins = _lock_admins(db)
        if len(admins) <= 1:
            raise HTTPException(status_code=409, detail="Нельзя разжаловать последнего администратора")

    user.username = payload.username
    user.full_name = payload.full_name
    user.is_admin = payload.is_admin
    if payload.password is not None:
        user.password_hash = hash_password(payload.password)
    _commit(db)
    return user


@router.delete("/{user_id}")
def delete_user(
    user_id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
    csrf: None = Depends(verify_csrf),
):
    user = db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
    if user.id == admin.id:
        raise HTTPException(status_code=409, detail="Нельзя удалить собственную учётную запись")
    if user.is_admin:
        admins = _lock_admins(db)
        if len(admins) <= 1:
            raise HTTPException(status_code=409, detail="Нельзя удалить последнего администратора")

    db.query(Component).filter(Component.created_by_id == user.id).update(
        {Component.created_by_id: None}, synchronize_session=False
    )
    db.query(Component).filter(Component.updated_by_id == user.id).update(
        {Component.updated_by_id: None}, synchronize_session=False
    )
    db.query(Document).filter(Document.created_by_id == user.id).update(
        {Document.created_by_id: None}, synchronize_session=False
    )
    db.delete(user)
    _commit(db)
    return {"ok": True}
