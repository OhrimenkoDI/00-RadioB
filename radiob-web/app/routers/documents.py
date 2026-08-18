import uuid
from pathlib import Path

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from app.config import MAX_UPLOAD_SIZE, UPLOAD_DIR
from app.database import get_db
from app.models import Component, Document, User
from app.schemas import DocumentIn, DocumentOut
from app.security import get_current_user

router = APIRouter(tags=["documents"])


def _component_dir(component_id: int) -> Path:
    d = UPLOAD_DIR / str(component_id)
    d.mkdir(parents=True, exist_ok=True)
    return d


@router.get("/api/components/{component_id}/documents", response_model=list[DocumentOut])
def list_documents(
    component_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    if not db.get(Component, component_id):
        raise HTTPException(status_code=404, detail="Компонент не найден")
    return (
        db.query(Document)
        .filter(Document.component_id == component_id)
        .order_by(Document.title)
        .all()
    )


@router.post("/api/components/{component_id}/documents", response_model=DocumentOut)
async def upload_document(
    component_id: int,
    title: str = Form(""),
    comment: str = Form(""),
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    component = db.get(Component, component_id)
    if not component:
        raise HTTPException(status_code=404, detail="Компонент не найден")

    data = await file.read()
    if len(data) > MAX_UPLOAD_SIZE:
        raise HTTPException(status_code=413, detail="Файл слишком большой")

    original_name = file.filename or "file"
    suffix = Path(original_name).suffix
    stored_name = f"{uuid.uuid4().hex}{suffix}"
    dest = _component_dir(component_id) / stored_name
    dest.write_bytes(data)

    document = Document(
        component_id=component_id,
        title=title or Path(original_name).stem,
        comment=comment,
        original_filename=original_name,
        stored_path=f"{component_id}/{stored_name}",
        content_type=file.content_type or "application/octet-stream",
        size_bytes=len(data),
        created_by_id=user.id,
    )
    db.add(document)
    db.commit()
    db.refresh(document)
    return document


@router.put("/api/documents/{document_id}", response_model=DocumentOut)
def update_document(
    document_id: int,
    payload: DocumentIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    document = db.get(Document, document_id)
    if not document:
        raise HTTPException(status_code=404, detail="Документ не найден")
    document.title = payload.title
    document.comment = payload.comment
    db.commit()
    db.refresh(document)
    return document


@router.delete("/api/documents/{document_id}")
def delete_document(
    document_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    document = db.get(Document, document_id)
    if not document:
        raise HTTPException(status_code=404, detail="Документ не найден")
    file_path = UPLOAD_DIR / document.stored_path
    db.delete(document)
    db.commit()
    if file_path.exists():
        file_path.unlink()
    return {"ok": True}


@router.get("/api/documents/{document_id}/download")
def download_document(
    document_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    document = db.get(Document, document_id)
    if not document:
        raise HTTPException(status_code=404, detail="Документ не найден")
    file_path = UPLOAD_DIR / document.stored_path
    if not file_path.exists():
        raise HTTPException(status_code=404, detail="Файл не найден на диске")
    return FileResponse(
        path=file_path,
        media_type=document.content_type or "application/octet-stream",
        filename=document.original_filename or file_path.name,
    )
