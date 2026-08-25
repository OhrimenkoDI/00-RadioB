import uuid
from pathlib import Path

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session, joinedload

from app.config import MAX_UPLOAD_SIZE, UPLOAD_DIR
from app.database import get_db
from app.models import Component, ComponentImage, ImageAsset, StorageLocation, User
from app.schemas import ImageAssetOut
from app.security import get_current_user, verify_csrf


router = APIRouter(prefix="/api", tags=["images"])
IMAGE_UPLOAD_LIMIT = min(MAX_UPLOAD_SIZE, 15 * 1024 * 1024)
IMAGE_CHUNK_SIZE = 1024 * 1024


def _detect_image(header: bytes) -> tuple[str, str] | None:
    if header.startswith(b"\x89PNG\r\n\x1a\n"):
        return ".png", "image/png"
    if header.startswith(b"\xff\xd8\xff"):
        return ".jpg", "image/jpeg"
    if header.startswith((b"GIF87a", b"GIF89a")):
        return ".gif", "image/gif"
    if header.startswith(b"RIFF") and header[8:12] == b"WEBP":
        return ".webp", "image/webp"
    return None


def _safe_image_path(stored_path: str) -> Path:
    root = UPLOAD_DIR.resolve()
    candidate = (root / stored_path).resolve()
    if not candidate.is_relative_to(root):
        raise HTTPException(status_code=500, detail="Некорректный путь изображения")
    return candidate


async def _store_image(file: UploadFile, user_id: int) -> tuple[ImageAsset, Path]:
    first = await file.read(64)
    detected = _detect_image(first)
    if detected is None:
        raise HTTPException(status_code=415, detail="Поддерживаются JPEG, PNG, GIF и WebP")
    suffix, content_type = detected
    original_name = Path((file.filename or "image").replace("\\", "/")).name[:255]
    token = uuid.uuid4().hex
    relative = Path("images") / token[:2] / f"{token}{suffix}"
    destination = UPLOAD_DIR / relative
    temporary = destination.with_suffix(destination.suffix + ".uploading")
    destination.parent.mkdir(parents=True, exist_ok=True)
    size = len(first)
    try:
        with temporary.open("xb") as output:
            output.write(first)
            while chunk := await file.read(IMAGE_CHUNK_SIZE):
                size += len(chunk)
                if size > IMAGE_UPLOAD_LIMIT:
                    raise HTTPException(status_code=413, detail="Изображение слишком большое")
                output.write(chunk)
        temporary.replace(destination)
    except Exception:
        temporary.unlink(missing_ok=True)
        destination.unlink(missing_ok=True)
        raise
    asset = ImageAsset(
        original_filename=original_name,
        stored_path=relative.as_posix(),
        content_type=content_type,
        size_bytes=size,
        created_by_id=user_id,
    )
    return asset, destination


def _out(asset: ImageAsset, position: int | None = None) -> dict:
    return {
        "id": asset.id,
        "original_filename": asset.original_filename,
        "content_type": asset.content_type,
        "size_bytes": asset.size_bytes,
        "url": f"/api/images/{asset.id}",
        "position": position,
    }


def _remove_file(asset: ImageAsset | None) -> None:
    if asset is None:
        return
    try:
        _safe_image_path(asset.stored_path).unlink(missing_ok=True)
    except OSError:
        pass


@router.get("/images/{asset_id}")
def get_image(
    asset_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    asset = db.get(ImageAsset, asset_id)
    if not asset:
        raise HTTPException(status_code=404, detail="Изображение не найдено")
    path = _safe_image_path(asset.stored_path)
    if not path.is_file():
        raise HTTPException(status_code=404, detail="Файл изображения не найден")
    return FileResponse(
        path,
        media_type=asset.content_type,
        headers={"Content-Disposition": "inline", "X-Content-Type-Options": "nosniff"},
    )


@router.get("/components/{component_id}/images", response_model=list[ImageAssetOut])
def list_component_images(
    component_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    if not db.get(Component, component_id):
        raise HTTPException(status_code=404, detail="Компонент не найден")
    rows = (
        db.query(ComponentImage)
        .options(joinedload(ComponentImage.asset))
        .filter(ComponentImage.component_id == component_id)
        .order_by(ComponentImage.position)
        .all()
    )
    return [_out(row.asset, row.position) for row in rows]


@router.post("/components/{component_id}/images/{position}", response_model=ImageAssetOut)
async def upload_component_image(
    component_id: int,
    position: int,
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    if position not in range(1, 5):
        raise HTTPException(status_code=422, detail="Позиция изображения должна быть от 1 до 4")
    if not db.get(Component, component_id):
        raise HTTPException(status_code=404, detail="Компонент не найден")
    asset, destination = await _store_image(file, user.id)
    old_asset = None
    try:
        link = (
            db.query(ComponentImage)
            .options(joinedload(ComponentImage.asset))
            .filter(ComponentImage.component_id == component_id, ComponentImage.position == position)
            .one_or_none()
        )
        db.add(asset)
        if link is None:
            link = ComponentImage(component_id=component_id, position=position, asset=asset)
            db.add(link)
        else:
            old_asset = link.asset
            link.asset = asset
            db.delete(old_asset)
        db.commit()
    except Exception:
        db.rollback()
        destination.unlink(missing_ok=True)
        raise
    _remove_file(old_asset)
    return _out(asset, position)


@router.delete("/components/{component_id}/images/{position}")
def delete_component_image(
    component_id: int,
    position: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    link = (
        db.query(ComponentImage)
        .options(joinedload(ComponentImage.asset))
        .filter(ComponentImage.component_id == component_id, ComponentImage.position == position)
        .one_or_none()
    )
    if not link:
        raise HTTPException(status_code=404, detail="Изображение не найдено")
    asset = link.asset
    db.delete(link)
    db.delete(asset)
    db.commit()
    _remove_file(asset)
    return {"ok": True}


@router.post("/storage-locations/{location_id}/image", response_model=ImageAssetOut)
async def upload_location_image(
    location_id: int,
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    location = db.get(StorageLocation, location_id)
    if not location:
        raise HTTPException(status_code=404, detail="Место хранения не найдено")
    asset, destination = await _store_image(file, user.id)
    old_asset = location.image_asset
    try:
        db.add(asset)
        location.image_asset = asset
        location.updated_by_id = user.id
        if old_asset:
            db.delete(old_asset)
        db.commit()
    except Exception:
        db.rollback()
        destination.unlink(missing_ok=True)
        raise
    _remove_file(old_asset)
    return _out(asset)


@router.delete("/storage-locations/{location_id}/image")
def delete_location_image(
    location_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    location = db.get(StorageLocation, location_id)
    if not location:
        raise HTTPException(status_code=404, detail="Место хранения не найдено")
    asset = location.image_asset
    if not asset:
        raise HTTPException(status_code=404, detail="Изображение не найдено")
    location.image_asset = None
    db.delete(asset)
    db.commit()
    _remove_file(asset)
    return {"ok": True}
