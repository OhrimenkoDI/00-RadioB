import hashlib
import os

from fastapi import Depends, FastAPI, HTTPException, Request, status
from fastapi.responses import HTMLResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from starlette.middleware.sessions import SessionMiddleware
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.config import BASE_DIR, SESSION_HTTPS_ONLY, SESSION_SECRET, UPLOAD_DIR
from app.database import get_db
from app.models import User
from app.routers import auth, components, documents, images, inventory, locations, meta, users
from app.security import require_admin

app = FastAPI(title="RadioB")

app.add_middleware(
    SessionMiddleware,
    secret_key=SESSION_SECRET,
    session_cookie="radiob_session",
    same_site="lax",
    https_only=SESSION_HTTPS_ONLY,
    max_age=60 * 60 * 24 * 30,
)

app.mount("/static", StaticFiles(directory=BASE_DIR / "app" / "static"), name="static")
templates = Jinja2Templates(directory=BASE_DIR / "app" / "templates")
STYLE_VERSION = hashlib.sha256(
    (BASE_DIR / "app" / "static" / "style.css").read_bytes()
).hexdigest()[:12]

app.include_router(auth.router)
app.include_router(components.router)
app.include_router(documents.router)
app.include_router(images.router)
app.include_router(inventory.router)
app.include_router(locations.router)
app.include_router(meta.router)
app.include_router(users.router)


@app.exception_handler(HTTPException)
async def http_exception_handler(request: Request, exc: HTTPException):
    if request.url.path.startswith("/api/"):
        return JSONResponse(status_code=exc.status_code, content={"detail": exc.detail})
    return HTMLResponse(status_code=exc.status_code, content=str(exc.detail))


@app.get("/", response_class=HTMLResponse)
def index(request: Request):
    return templates.TemplateResponse(
        "index.html",
        {"request": request, "style_version": STYLE_VERSION},
    )


@app.get("/admin/users", response_class=HTMLResponse)
def admin_users(request: Request, user: User = Depends(require_admin)):
    return templates.TemplateResponse(
        "admin_users.html",
        {"request": request, "style_version": STYLE_VERSION},
    )


@app.get("/healthz")
def healthz(db: Session = Depends(get_db)):
    try:
        db.execute(text("SELECT 1"))
    except Exception as exc:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="База данных недоступна") from exc
    if not UPLOAD_DIR.is_dir() or not os.access(UPLOAD_DIR, os.W_OK):
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Каталог uploads недоступен")
    return {"ok": True}
