# RadioB — веб-версия

Веб-переработка старого приложения RadioB (Visual FoxPro) для учёта хранения
радиокомпонентов и прикреплённых к ним документов (даташиты и т.п.). Одностраничное
браузерное приложение на FastAPI + PostgreSQL, многопользовательское, с логином/паролем.

## Структура данных

- **components** — карточка компонента: номинал, тип, значение, корпус, количество,
  ячейка хранения, описание.
- **documents** — документы, привязанные к компоненту (файл + название + описание).
- **users** — учётные записи для входа.
- **storage_locations** — стандартная иерархия: склад → стеллаж → коробка → зона коробки.
- **stock_balances / inventory_movements** — остатки по местам и неизменяемая история прихода,
  расхода и перемещений.
- **image_assets / component_images** — изображения мест хранения и до четырёх изображений детали.

Количество и ячейка в карточке детали теперь вычисляются из складских остатков. Менять их напрямую
нельзя: используйте блок **Остатки по местам хранения**. Картинку можно выбрать, перетащить в область
изображения или вставить из буфера обмена. При обновлении до миграции `0004` существующие значения
`cell` и `quantity` автоматически переносятся в склад «Импортированные данные» и начальные остатки.

Перенос старых данных (DBF/PDF) не выполнялся — база создаётся с нуля.

## Развёртывание на Linux-сервере (Docker, рекомендуется)

Требуется Docker и Docker Compose.

```bash
cp .env.example .env
# Сгенерируйте значения и внесите их в .env:
openssl rand -hex 24  # POSTGRES_PASSWORD
openssl rand -hex 32  # SESSION_SECRET

docker compose up -d --build
```

При первом запуске `app` автоматически применит миграции (`alembic upgrade head`).
Создайте первого пользователя:

```bash
docker compose exec app python -m scripts.create_admin admin --admin
```

Пароль вводится скрыто, должен содержать не менее 10 символов и не более 72 байт UTF-8.

По умолчанию порт привязан только к `127.0.0.1`; проверяйте приложение на самом сервере
или через SSH tunnel. Временная установка `APP_BIND_ADDRESS=0.0.0.0` откроет HTTP в LAN,
но не рекомендуется для постоянной эксплуатации.
Для постоянной эксплуатации настройте HTTPS reverse proxy, закройте прямой доступ к порту
8000 и установите `SESSION_HTTPS_ONLY=true`. По открытому HTTP логин и cookie могут быть
перехвачены даже в локальной сети.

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
export SESSION_HTTPS_ONLY=false  # true после настройки HTTPS

alembic upgrade head
python -m scripts.create_admin admin --admin

uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Для автозапуска оформите как systemd-сервис (`ExecStart=.venv/bin/uvicorn app.main:app
--host 0.0.0.0 --port 8000`, `WorkingDirectory=` — путь к проекту, переменные окружения
через `Environment=` или `EnvironmentFile=`), либо поставьте nginx как reverse proxy перед
uvicorn для доступа по 80/443 порту и HTTPS.

## Переменные окружения

| Переменная       | Назначение                                             | По умолчанию |
|------------------|---------------------------------------------------------|--------------|
| `DATABASE_URL`   | строка подключения SQLAlchemy к PostgreSQL; обязательна  | нет |
| `SESSION_SECRET` | минимум 32 случайных символа для подписи cookie; обязателен | нет |
| `SESSION_HTTPS_ONLY` | флаг Secure для cookie; включить после настройки HTTPS | `false` |
| `UPLOAD_DIR`     | каталог хранения загруженных файлов                     | `./uploads` |
| `MAX_UPLOAD_SIZE`| максимальный размер загружаемого файла, байт             | 50 МБ |
| `ALLOWED_UPLOAD_EXTENSIONS` | разрешённые расширения через запятую | документы и изображения |
| `APP_BIND_ADDRESS` | адрес публикации порта контейнера | `127.0.0.1` |
| `APP_PORT` | локальный порт публикации веб-приложения | `8000` |

## Управление пользователями

```bash
python -m scripts.create_admin <логин> [--admin] [--full-name "Имя Фамилия"]
```
Повторный запуск с тем же логином обновляет пароль существующего пользователя.
Только администраторы могут удалять компоненты и документы. Просмотр, добавление и
изменение доступны всем вошедшим пользователям общего склада.

После входа администратору доступна отдельная страница **Пользователи** по адресу
`/admin/users`. На ней можно создавать и редактировать учётные записи, менять пароль и
роль, а также удалять пользователей. Нельзя удалить себя, удалить последнего
администратора или снять права администратора у собственной учётной записи.

## Разработка локально

```bash
docker compose up -d db
export DATABASE_URL="postgresql+psycopg://radiob:radiob@localhost:5432/radiob"
export SESSION_SECRET="$(python -c 'import secrets;print(secrets.token_hex(32))')"
export SESSION_HTTPS_ONLY=false
alembic upgrade head
python -m scripts.create_admin admin --admin
uvicorn app.main:app --reload
```

## Резервное копирование

Для полного восстановления нужны одновременно дамп PostgreSQL и volume `uploads-data`.
Делайте согласованный backup БД и файлов и периодически проверяйте восстановление на
отдельном стенде.

## Импорт из Visual FoxPro

Импортёр читает актуальные `DATA/base.dbf`, `DATA/datafile/filelist.dbf` и каталог
`fileoff`. Записи, помеченные FoxPro как удалённые, пропускаются. Сначала выполните
проверку без изменения базы:

```bash
docker compose run --rm \
  -v /mnt/c/Users/OkhrimenkoDI/YandexDisk/2019-ODI/2019-OIR/00-RadioB:/legacy:ro \
  app python -m scripts.import_vfp /legacy
```

После проверки примените импорт:

```bash
docker compose run --rm \
  -v /mnt/c/Users/OkhrimenkoDI/YandexDisk/2019-ODI/2019-OIR/00-RadioB:/legacy:ro \
  app python -m scripts.import_vfp /legacy --apply --created-by admin
```

Исходные номера FoxPro сохраняются в уникальных `legacy_id`, поэтому повторный запуск
не создаёт дубликаты. Физические документы копируются в volume `uploads-data`; старые
DBF и PDF не изменяются.
