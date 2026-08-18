from fastapi import APIRouter, Depends
from sqlalchemy import distinct
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Component, User
from app.security import get_current_user

router = APIRouter(prefix="/api/meta", tags=["meta"])


def _distinct_values(db: Session, column) -> list[str]:
    rows = db.query(distinct(column)).filter(column != "").order_by(column).all()
    return [r[0] for r in rows]


@router.get("/types", response_model=list[str])
def types(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    return _distinct_values(db, Component.type)


@router.get("/cases", response_model=list[str])
def cases(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    return _distinct_values(db, Component.case_type)


@router.get("/cells", response_model=list[str])
def cells(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    return _distinct_values(db, Component.cell)
