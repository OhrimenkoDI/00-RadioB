"""Создать (или обновить пароль) пользователя.

Использование:
    python -m scripts.create_admin <username> [--admin]
"""
import argparse
import getpass
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from app.database import SessionLocal
from app.models import User
from app.security import hash_password


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("username")
    parser.add_argument("--password-stdin", action="store_true")
    parser.add_argument("--full-name", default="")
    parser.add_argument("--admin", action="store_true")
    args = parser.parse_args()
    username = args.username.strip()
    if not username or len(username) > 50:
        parser.error("Логин должен содержать от 1 до 50 символов")
    if len(args.full_name) > 150:
        parser.error("Полное имя не должно превышать 150 символов")
    password = sys.stdin.readline().rstrip("\r\n") if args.password_stdin else getpass.getpass("Пароль: ")
    if len(password) < 10:
        parser.error("Пароль должен содержать не менее 10 символов")
    if len(password.encode("utf-8")) > 72:
        parser.error("Пароль не должен превышать 72 байта в UTF-8 (ограничение bcrypt)")

    db = SessionLocal()
    try:
        user = db.query(User).filter(User.username == username).first()
        if user:
            user.password_hash = hash_password(password)
            user.is_admin = args.admin or user.is_admin
            if args.full_name:
                user.full_name = args.full_name
            print(f"Пользователь '{username}' обновлён.")
        else:
            user = User(
                username=username,
                password_hash=hash_password(password),
                full_name=args.full_name,
                is_admin=args.admin,
            )
            db.add(user)
            print(f"Пользователь '{username}' создан.")
        db.commit()
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


if __name__ == "__main__":
    main()
