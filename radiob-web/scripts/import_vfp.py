"""Import live RadioB records from Visual FoxPro DBF files.

Dry run (default):
    python -m scripts.import_vfp /legacy

Apply:
    python -m scripts.import_vfp /legacy --apply --created-by admin
"""

import argparse
import mimetypes
from pathlib import Path, PureWindowsPath
import shutil
import struct
import uuid
from decimal import Decimal

from app.config import UPLOAD_DIR
from app.database import SessionLocal
from app.models import Component, Document, User


class DbfTable:
    def __init__(self, path: Path, encoding: str = "cp1251"):
        self.path = path
        self.encoding = encoding
        self.deleted_count = 0

    def read_live_rows(self) -> list[dict]:
        with self.path.open("rb") as source:
            header = source.read(32)
            if len(header) != 32:
                raise ValueError(f"Повреждён заголовок DBF: {self.path}")
            record_count = struct.unpack("<I", header[4:8])[0]
            header_length = struct.unpack("<H", header[8:10])[0]
            record_length = struct.unpack("<H", header[10:12])[0]
            fields = []
            offset = 1
            while source.tell() < header_length:
                descriptor = source.read(32)
                if not descriptor or descriptor[0] == 0x0D:
                    break
                name = descriptor[:11].split(b"\0", 1)[0].decode("ascii")
                field_type = chr(descriptor[11])
                length = descriptor[16]
                decimals = descriptor[17]
                fields.append((name, field_type, offset, length, decimals))
                offset += length
            source.seek(header_length)

            rows = []
            for _ in range(record_count):
                record = source.read(record_length)
                if len(record) != record_length:
                    raise ValueError(f"DBF оборван посередине записи: {self.path}")
                if record[0:1] == b"*":
                    self.deleted_count += 1
                    continue
                row = {}
                for name, field_type, field_offset, length, decimals in fields:
                    raw = record[field_offset : field_offset + length]
                    row[name] = self._decode(raw, field_type, decimals)
                rows.append(row)
            return rows

    def _decode(self, raw: bytes, field_type: str, decimals: int):
        if field_type == "I":
            return struct.unpack("<i", raw)[0]
        if field_type in {"N", "F"}:
            value = raw.decode("ascii", "ignore").strip()
            if not value:
                return None
            return Decimal(value) if decimals else int(value)
        if field_type == "L":
            return raw[:1].upper() in {b"T", b"Y"}
        if field_type == "D":
            return raw.decode("ascii", "ignore").strip() or None
        return raw.rstrip(b" \0").decode(self.encoding, "strict")


def _load_source(legacy_root: Path, encoding: str):
    component_table = DbfTable(legacy_root / "DATA" / "base.dbf", encoding)
    document_table = DbfTable(legacy_root / "DATA" / "datafile" / "filelist.dbf", encoding)
    components = component_table.read_live_rows()
    documents = document_table.read_live_rows()
    return component_table, document_table, components, documents


def _validate_source(legacy_root: Path, components: list[dict], documents: list[dict]) -> dict:
    component_ids = [row["NUMBASE"] for row in components]
    document_ids = [row["NUMFIL"] for row in documents]
    if len(component_ids) != len(set(component_ids)):
        raise ValueError("В base.dbf найдены повторяющиеся NUMBASE")
    if len(document_ids) != len(set(document_ids)):
        raise ValueError("В filelist.dbf найдены повторяющиеся NUMFIL")

    component_id_set = set(component_ids)
    missing_links = [row["NUMFIL"] for row in documents if row["NUMCRA"] not in component_id_set]
    if missing_links:
        raise ValueError(f"Документы с отсутствующим компонентом: {missing_links}")

    file_dir = legacy_root / "fileoff"
    missing_files = [row["FILENAME"] for row in documents if not (file_dir / row["FILENAME"]).is_file()]
    if missing_files:
        raise ValueError(f"Отсутствуют файлы: {missing_files}")

    negative_quantities = [row["NUMBASE"] for row in components if (row["COUNT"] or 0) < 0]
    if negative_quantities:
        raise ValueError(f"Отрицательное количество у компонентов: {negative_quantities}")

    return {
        "components": len(components),
        "documents": len(documents),
        "unique_files": len({row["FILENAME"] for row in documents}),
    }


def _copy_document(source: Path, component_id: int, original_name: str) -> tuple[str, int, str, Path]:
    suffix = Path(original_name).suffix.lower() or source.suffix.lower()
    stored_name = f"{uuid.uuid4().hex}{suffix}"
    component_dir = UPLOAD_DIR / str(component_id)
    component_dir.mkdir(parents=True, exist_ok=True)
    destination = component_dir / stored_name
    temporary = component_dir / f".{stored_name}.importing"
    shutil.copy2(source, temporary)
    temporary.replace(destination)
    content_type = (mimetypes.guess_type(original_name)[0] or "application/octet-stream")[:100]
    return f"{component_id}/{stored_name}", destination.stat().st_size, content_type, destination


def apply_import(
    legacy_root: Path,
    components: list[dict],
    documents: list[dict],
    created_by_username: str,
) -> dict:
    db = SessionLocal()
    created_files: list[Path] = []
    created_components = 0
    skipped_components = 0
    created_documents = 0
    skipped_documents = 0
    try:
        creator = db.query(User).filter(User.username == created_by_username).one_or_none()
        if not creator:
            raise ValueError(f"Пользователь '{created_by_username}' не найден")

        component_map: dict[int, Component] = {}
        for row in components:
            legacy_id = row["NUMBASE"]
            component = db.query(Component).filter(Component.legacy_id == legacy_id).one_or_none()
            if component:
                skipped_components += 1
            else:
                component = Component(
                    legacy_id=legacy_id,
                    type=(row["TYPE"] or "").strip(),
                    nomin=(row["NOMIN"] or "").strip() or f"Без названия {legacy_id}",
                    value=row["REAL"],
                    case_type=(row["CASE"] or "").strip(),
                    quantity=int(row["COUNT"] or 0),
                    cell=(row["BOX"] or "").strip(),
                    description=(row["DESCR"] or "").strip(),
                    created_by_id=creator.id,
                    updated_by_id=creator.id,
                )
                db.add(component)
                db.flush()
                created_components += 1
            component_map[legacy_id] = component

        for row in documents:
            legacy_id = row["NUMFIL"]
            if db.query(Document).filter(Document.legacy_id == legacy_id).first():
                skipped_documents += 1
                continue
            component = component_map[row["NUMCRA"]]
            source = legacy_root / "fileoff" / row["FILENAME"]
            original_name = PureWindowsPath(row["OLDNAME"] or row["FILENAME"]).name
            stored_path, size_bytes, content_type, destination = _copy_document(
                source, component.id, original_name
            )
            created_files.append(destination)
            db.add(
                Document(
                    legacy_id=legacy_id,
                    component_id=component.id,
                    title=(row["NAME"] or Path(original_name).stem).strip()[:150],
                    comment=(row["COMMENT"] or "").strip(),
                    original_filename=original_name[:255],
                    stored_path=stored_path,
                    content_type=content_type,
                    size_bytes=size_bytes,
                    created_by_id=creator.id,
                )
            )
            created_documents += 1

        db.commit()
        return {
            "created_components": created_components,
            "skipped_components": skipped_components,
            "created_documents": created_documents,
            "skipped_documents": skipped_documents,
        }
    except Exception:
        db.rollback()
        for path in created_files:
            path.unlink(missing_ok=True)
            try:
                path.parent.rmdir()
            except OSError:
                pass
        raise
    finally:
        db.close()


def main() -> None:
    parser = argparse.ArgumentParser(description="Импорт RadioB из Visual FoxPro")
    parser.add_argument("legacy_root", type=Path, help="Каталог старого проекта RadioB")
    parser.add_argument("--encoding", default="cp1251")
    parser.add_argument("--created-by", default="admin")
    parser.add_argument("--apply", action="store_true", help="Записать данные; без флага выполняется dry-run")
    args = parser.parse_args()

    legacy_root = args.legacy_root.resolve()
    component_table, document_table, components, documents = _load_source(legacy_root, args.encoding)
    summary = _validate_source(legacy_root, components, documents)
    print(f"Компоненты: {summary['components']} (помечено удалёнными: {component_table.deleted_count})")
    print(f"Документы: {summary['documents']} (помечено удалёнными: {document_table.deleted_count})")
    print(f"Уникальные физические файлы: {summary['unique_files']}")

    if not args.apply:
        print("Dry-run завершён: PostgreSQL и uploads не изменены.")
        return

    result = apply_import(legacy_root, components, documents, args.created_by)
    print(f"Создано компонентов: {result['created_components']}; пропущено: {result['skipped_components']}")
    print(f"Создано документов: {result['created_documents']}; пропущено: {result['skipped_documents']}")


if __name__ == "__main__":
    main()
