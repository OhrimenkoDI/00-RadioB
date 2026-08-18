# RadioB — веб-версия

Веб-переработка старого приложения RadioB (Visual FoxPro) для учёта хранения
радиокомпонентов и прикреплённых к ним документов (даташиты и т.п.). Одностраничное
браузерное приложение на FastAPI + PostgreSQL, многопользовательское, с логином/паролем.

## Структура данных

- **components** — карточка компонента: номинал, тип, значение, корпус, количество,
  ячейка хранения, описание.
- **documents** — документы, привязанные к компоненту (файл + название + описание).
- **users** — учётные записи для входа.

Перенос старых данных (DBF/PDF) не выполнялся — база создаётся с нуля.

## Развёртывание на Linux-сервере (Docker, рекомендуется)

Требуется Docker и Docker Compose.

```bash
cp .env.example .env
# отредактируйте .env: задайте POSTGRES_PASSWORD, SESSION_SECRET, ADMIN_USERNAME/ADMIN_PASSWORD

docker compose up -d --build
```

При первом запуске `app` автоматически применит миграции (`alembic upgrade head`).
Создайте первого пользователя:

```bash
docker compose exec app python -m scripts.create_admin admin "СтройныйПароль123" --admin
```

Приложение будет доступно на `http://<адрес-сервера>:8000`.

Для остановки: `docker compose down` (данные БД и загруженные файлы сохраняются в
именованных volume `db-data` и `uploads-data`).

## Развёртывание без Docker (venv + systemd)

```bash
sudo apt install python3-venv postgresql
sudo -u postgres createuser radiob -P
sudo -u postgres createdb radiob -O radiob

python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

export DATABASE_URL="postgresql+psycopg://radiob:<пароль>@localhost:5432/radiob"
export SESSION_SECRET="$(python -c 'import secrets;print(secrets.token_hex(32))')"

alembic upgrade head
python -m scripts.create_admin admin "СтройныйПароль123" --admin

uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Для автозапуска оформите как systemd-сервис (`ExecStart=.venv/bin/uvicorn app.main:app
--host 0.0.0.0 --port 8000`, `WorkingDirectory=` — путь к проекту, переменные окружения
через `Environment=` или `EnvironmentFile=`), либо поставьте nginx как reverse proxy перед
uvicorn для доступа по 80/443 порту и HTTPS.

## Переменные окружения

| Переменная       | Назначение                                             | По умолчанию |
|------------------|---------------------------------------------------------|--------------|
| `DATABASE_URL`   | строка подключения SQLAlchemy к PostgreSQL              | локальный `radiob@localhost` |
| `SESSION_SECRET` | секрет для подписи cookie-сессий (обязательно сменить)  | `dev-secret-change-me` |
| `UPLOAD_DIR`     | каталог хранения загруженных файлов                     | `./uploads` |
| `MAX_UPLOAD_SIZE`| максимальный размер загружаемого файла, байт             | 50 МБ |

## Управление пользователями

```bash
python -m scripts.create_admin <логин> <пароль> [--admin] [--full-name "Имя Фамилия"]
```
Повторный запуск с тем же логином обновляет пароль существующего пользователя.

## Разработка локально

```bash
docker compose up -d db
export DATABASE_URL="postgresql+psycopg://radiob:radiob@localhost:5432/radiob"
export SESSION_SECRET=dev
alembic upgrade head
python -m scripts.create_admin admin admin --admin
uvicorn app.main:app --reload
```
