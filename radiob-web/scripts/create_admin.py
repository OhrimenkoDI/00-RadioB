"""Создать (или обновить пароль) пользователя.

Использование:
    python -m scripts.create_admin <username> <password> [--admin]
"""
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from app.database import SessionLocal
from app.models import User
from app.security import hash_password


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("username")
    parser.add_argument("password")
    parser.add_argument("--full-name", default="")
    parser.add_argument("--admin", action="store_true")
    args = parser.parse_args()

    db = SessionLocal()
    try:
        user = db.query(User).filter(User.username == args.username).first()
        if user:
            user.password_hash = hash_password(args.password)
            user.is_admin = args.admin or user.is_admin
            if args.full_name:
                user.full_name = args.full_name
            print(f"Пользователь '{args.username}' обновлён.")
        else:
            user = User(
                username=args.username,
                password_hash=hash_password(args.password),
                full_name=args.full_name,
                is_admin=args.admin,
            )
            db.add(user)
            print(f"Пользователь '{args.username}' создан.")
        db.commit()
    finally:
        db.close()


if __name__ == "__main__":
    main()
