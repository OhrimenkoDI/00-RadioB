import secrets
import threading
import time
from collections import deque

from fastapi import APIRouter, Depends, HTTPException, Request, Response, status
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import User
from app.schemas import LoginRequest, UserOut
from app.security import get_current_user, verify_csrf, verify_password

router = APIRouter(prefix="/api/auth", tags=["auth"])
LOGIN_WINDOW_SECONDS = 300
LOGIN_MAX_ATTEMPTS = 5
_login_failures: dict[tuple[str, str], deque[float]] = {}
_login_lock = threading.Lock()


def _login_key(request: Request, username: str) -> tuple[str, str]:
    client_ip = request.client.host if request.client else "unknown"
    return client_ip, username.casefold()


def _check_login_rate_limit(key: tuple[str, str]) -> None:
    cutoff = time.monotonic() - LOGIN_WINDOW_SECONDS
    with _login_lock:
        failures = _login_failures.get(key)
        if failures is None:
            return
        while failures and failures[0] < cutoff:
            failures.popleft()
        if not failures:
            _login_failures.pop(key, None)
            return
        if len(failures) >= LOGIN_MAX_ATTEMPTS:
            raise HTTPException(status_code=429, detail="Слишком много попыток входа. Повторите позже")


def _record_login_failure(key: tuple[str, str]) -> None:
    with _login_lock:
        if key not in _login_failures and len(_login_failures) >= 10_000:
            _login_failures.pop(next(iter(_login_failures)))
        _login_failures.setdefault(key, deque()).append(time.monotonic())


@router.post("/login", response_model=UserOut)
def login(payload: LoginRequest, request: Request, response: Response, db: Session = Depends(get_db)):
    rate_key = _login_key(request, payload.username)
    _check_login_rate_limit(rate_key)
    user = db.query(User).filter(User.username == payload.username).first()
    if not user or not verify_password(payload.password, user.password_hash):
        _record_login_failure(rate_key)
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Неверное имя пользователя или пароль",
        )
    with _login_lock:
        _login_failures.pop(rate_key, None)
    request.session.clear()
    request.session["user_id"] = user.id
    request.session["csrf_token"] = secrets.token_urlsafe(32)
    response.headers["X-CSRF-Token"] = request.session["csrf_token"]
    return user


@router.post("/logout")
def logout(
    request: Request,
    user: User = Depends(get_current_user),
    csrf: None = Depends(verify_csrf),
):
    request.session.clear()
    return {"ok": True}


@router.get("/me", response_model=UserOut)
def me(request: Request, response: Response, user: User = Depends(get_current_user)):
    response.headers["X-CSRF-Token"] = request.session["csrf_token"]
    return user
