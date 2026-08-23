import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent

DATABASE_URL = os.environ.get("DATABASE_URL", "")
if not DATABASE_URL:
    raise RuntimeError("DATABASE_URL is required")

SESSION_SECRET = os.environ.get("SESSION_SECRET", "")
if len(SESSION_SECRET) < 32 or SESSION_SECRET in {
    "dev-secret-change-me",
    "please-change-me",
    "change-me-to-a-random-string",
}:
    raise RuntimeError("SESSION_SECRET must contain at least 32 random characters")

SESSION_HTTPS_ONLY = os.environ.get("SESSION_HTTPS_ONLY", "false").lower() in {
    "1",
    "true",
    "yes",
}

UPLOAD_DIR = Path(os.environ.get("UPLOAD_DIR", BASE_DIR / "uploads"))
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)

MAX_UPLOAD_SIZE = int(os.environ.get("MAX_UPLOAD_SIZE", 50 * 1024 * 1024))  # 50 MB
if MAX_UPLOAD_SIZE <= 0:
    raise RuntimeError("MAX_UPLOAD_SIZE must be positive")

ALLOWED_UPLOAD_EXTENSIONS = {
    ext.strip().lower()
    for ext in os.environ.get(
        "ALLOWED_UPLOAD_EXTENSIONS",
        ".pdf,.txt,.csv,.jpg,.jpeg,.png,.doc,.docx,.xls,.xlsx,.odt,.ods,.zip",
    ).split(",")
    if ext.strip()
}
if not ALLOWED_UPLOAD_EXTENSIONS:
    raise RuntimeError("ALLOWED_UPLOAD_EXTENSIONS must not be empty")
