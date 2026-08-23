import logging
import mimetypes
import uuid
from pathlib import Path

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from fastapi.responses import FileResponse
from pydantic import ValidationError
from sqlalchemy.orm import Session

from app.config import ALLOWED_UPLOAD_EXTENSIONS, MAX_UPLOAD_SIZE, UPLOAD_DIR
from app.database import get_db
from app.models import Component, Document, User
from app.schemas import DocumentIn, DocumentOut
from app.security import get_current_user, require_admin, verify_csrf

router = APIRouter(tags=["documents"])
logger = logging.getLogger(__name__)
UPLOAD_CHUNK_SIZE = 1024 * 1024


def _component_dir(component_id: int) -> Path:
    d = UPLOAD_DIR / str(component_id)
    d.mkdir(parents=True, exist_ok=True)
    return d


def _safe_upload_path(stored_path: str) -> Path:
    root = UPLOAD_DIR.resolve()
    candidate = (root / stored_path).resolve()
    if not candidate.is_relative_to(root):
        raise HTTPException(status_code=500, detail="Некорректный путь документа")
    return candidate


def _validate_upload_metadata(title: str, comment: str, filename: str) -> tuple[DocumentIn, str, str]:
    try:
        metadata = DocumentIn(title=title, comment=comment)
    except ValidationError as exc:
        raise HTTPException(status_code=422, detail=exc.errors()) from exc
    original_name = Path(filename.replace("\\", "/")).name or "file"
    if len(original_name) > 255:
        raise HTTPException(status_code=422, detail="Имя файла длиннее 255 символов")
    suffix = Path(original_name).suffix.lower()
    if suffix not in ALLOWED_UPLOAD_EXTENSIONS:
        raise HTTPException(status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE, detail="Тип файла не разрешён")
    content_type = (mimetypes.guess_type(original_name)[0] or "application/octet-stream")[:100]
    return metadata, original_name, content_type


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
    csrf: None = Depends(verify_csrf),
):
    component = db.get(Component, component_id)
    if not component:
        raise HTTPException(status_code=404, detail="Компонент не найден")

    metadata, original_name, content_type = _validate_upload_metadata(
        title, comment, file.filename or "file"
    )
    suffix = Path(original_name).suffix.lower()
    stored_name = f"{uuid.uuid4().hex}{suffix}"
    component_dir = _component_dir(component_id)
    dest = component_dir / stored_name
    temp = component_dir / f".{stored_name}.uploading"
    size_bytes = 0

    try:
        with temp.open("xb") as output:
            while chunk := await file.read(UPLOAD_CHUNK_SIZE):
                size_bytes += len(chunk)
                if size_bytes > MAX_UPLOAD_SIZE:
                    raise HTTPException(status_code=413, detail="Файл слишком большой")
                output.write(chunk)
        temp.replace(dest)

        document = Document(
            component_id=component_id,
            title=metadata.title or Path(original_name).stem[:150],
            comment=metadata.comment,
            original_filename=original_name,
            stored_path=f"{component_id}/{stored_name}",
            content_type=content_type,
            size_bytes=size_bytes,
            created_by_id=user.id,
        )
        db.add(document)
        db.commit()
    except Exception:
        db.rollback()
        temp.unlink(missing_ok=True)
        dest.unlink(missing_ok=True)
        raise
    return document


@router.put("/api/documents/{document_id}", response_model=DocumentOut)
def update_document(
    document_id: int,
    payload: DocumentIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    document = db.get(Document, document_id)
    if not document:
        raise HTTPException(status_code=404, detail="Документ не найден")
    document.title = payload.title
    document.comment = payload.comment
    try:
        db.commit()
    except Exception:
        db.rollback()
        raise
    return document


@router.delete("/api/documents/{document_id}")
def delete_document(
    document_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(require_admin),
    csrf: None = Depends(verify_csrf),
):
    document = db.get(Document, document_id)
    if not document:
        raise HTTPException(status_code=404, detail="Документ не найден")
    file_path = _safe_upload_path(document.stored_path)
    trash_path = UPLOAD_DIR / ".trash" / f"document-{document.id}-{uuid.uuid4().hex}"
    quarantined = False
    if file_path.exists():
        trash_path.parent.mkdir(parents=True, exist_ok=True)
        file_path.replace(trash_path)
        quarantined = True
    try:
        db.delete(document)
        db.commit()
    except Exception:
        db.rollback()
        if quarantined and trash_path.exists():
            file_path.parent.mkdir(parents=True, exist_ok=True)
            trash_path.replace(file_path)
        raise
    if quarantined:
        try:
            trash_path.unlink(missing_ok=True)
        except OSError:
            logger.exception("Не удалось очистить карантин документа %s", document_id)
    try:
        file_path.parent.rmdir()
    except OSError:
        pass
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
    file_path = _safe_upload_path(document.stored_path)
    if not file_path.is_file():
        raise HTTPException(status_code=404, detail="Файл не найден на диске")
    return FileResponse(
        path=file_path,
        media_type="application/octet-stream",
        filename=document.original_filename or file_path.name,
        headers={"X-Content-Type-Options": "nosniff"},
    )
