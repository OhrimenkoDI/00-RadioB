# RadioB Web: установка и эксплуатация

Этот документ описывает запуск RadioB Web на Windows через WSL Ubuntu и Docker Compose.

## 1. Расположение и адрес приложения

Каталог проекта в Windows:

```text
C:\Users\OkhrimenkoDI\YandexDisk\2019-ODI\2019-OIR\00-RadioB\radiob-web
```

Тот же каталог внутри WSL:

```text
/mnt/c/Users/OkhrimenkoDI/YandexDisk/2019-ODI/2019-OIR/00-RadioB/radiob-web
```

При текущей настройке приложение открывается по адресу:

```text
http://127.0.0.1:8001
```

Страница управления пользователями:

```text
http://127.0.0.1:8001/admin/users
```

## 2. Необходимые компоненты

- Windows с установленным WSL 2;
- дистрибутив Ubuntu в WSL;
- Docker Engine и Docker Compose внутри Ubuntu;
- включённая виртуализация в BIOS/UEFI.

Проверка WSL из PowerShell:

```powershell
wsl -l -v
```

Проверка Docker внутри Ubuntu:

```bash
docker --version
docker compose version
```

Если Docker уже установлен, для его автоматического запуска выполните один раз:

```bash
sudo systemctl enable --now docker
```

## 3. Первичная установка проекта

Откройте PowerShell и войдите в Ubuntu:

```powershell
wsl -d Ubuntu
```

Перейдите в каталог проекта:

```bash
cd /mnt/c/Users/OkhrimenkoDI/YandexDisk/2019-ODI/2019-OIR/00-RadioB/radiob-web
```

Создайте файл настроек из примера:

```bash
cp .env.example .env
```

Сгенерируйте два разных секретных значения:

```bash
openssl rand -hex 24
openssl rand -hex 32
```

Откройте `.env` и заполните параметры:

```dotenv
POSTGRES_PASSWORD=<первое_сгенерированное_значение>
SESSION_SECRET=<второе_сгенерированное_значение>
SESSION_HTTPS_ONLY=false
MAX_UPLOAD_SIZE=52428800
APP_BIND_ADDRESS=127.0.0.1
APP_PORT=8001
```

Не публикуйте `.env` и не передавайте находящиеся в нём пароли посторонним.

Соберите и запустите проект:

```bash
docker compose up -d --build
docker compose ps
```

При первом запуске приложение автоматически применит миграции базы данных.

Создайте первого администратора только после запуска контейнера `app`:

```bash
docker compose exec app python -m scripts.create_admin admin --admin
```

Команда запросит пароль интерактивно. Повторный запуск с тем же логином позволяет обновить пароль пользователя.

## 4. Запуск после перезагрузки компьютера

Откройте PowerShell:

```powershell
wsl -d Ubuntu
```

Затем выполните в Ubuntu:

```bash
sudo systemctl start docker
cd /mnt/c/Users/OkhrimenkoDI/YandexDisk/2019-ODI/2019-OIR/00-RadioB/radiob-web
docker compose up -d
docker compose ps
```

У сервисов задан режим `restart: unless-stopped`. После запуска Docker ранее созданные контейнеры обычно запускаются автоматически. Команда `docker compose up -d` безопасно проверяет и приводит весь проект в рабочее состояние.

## 5. Остановка и перезапуск

Перезапустить только веб-приложение:

```bash
docker compose restart app
```

Перезапустить приложение вместе с базой данных:

```bash
docker compose restart
```

Остановить и удалить контейнеры проекта, сохранив базу и загруженные файлы:

```bash
docker compose down
```

Снова запустить:

```bash
docker compose up -d
```

Не используйте `docker compose down -v`: параметр `-v` удаляет тома с базой данных и загруженными файлами.

## 6. Обновление приложения

Перед обновлением рекомендуется сделать резервную копию.

Если исходный код обновляется через Git:

```bash
cd /mnt/c/Users/OkhrimenkoDI/YandexDisk/2019-ODI/2019-OIR/00-RadioB/radiob-web
git status
git pull --ff-only
```

Если `git status` показывает локальные изменения, не удаляйте их. Сначала выясните их назначение или сохраните отдельной копией.

После получения новых файлов пересоберите приложение:

```bash
docker compose up -d --build
docker compose ps
```

Миграции выполняются автоматически при старте контейнера `app`. Отдельный ручной запуск при обычном обновлении не требуется.

Если менялись только настройки `.env`, достаточно:

```bash
docker compose up -d --force-recreate
```

## 7. Проверка состояния

Показать контейнеры проекта:

```bash
docker compose ps
```

Проверить приложение:

```bash
curl -fsS http://127.0.0.1:8001/healthz
```

Нормальный ответ:

```json
{"ok":true}
```

Последние сообщения приложения:

```bash
docker compose logs --tail=100 app
```

Просмотр сообщений в реальном времени:

```bash
docker compose logs -f app
```

Для выхода из режима просмотра нажмите `Ctrl+C`. Это не останавливает контейнер.

Сообщения базы данных:

```bash
docker compose logs --tail=100 db
```

## 8. Управление пользователями

Создать обычного пользователя:

```bash
docker compose exec app python -m scripts.create_admin operator
```

Создать администратора или обновить его пароль:

```bash
docker compose exec app python -m scripts.create_admin admin --admin
```

После входа администратор также может управлять пользователями через страницу `/admin/users`.

## 9. Резервное копирование

Для полного восстановления нужны две части:

1. дамп PostgreSQL;
2. загруженные документы и изображения из `/srv/app/uploads`.

Создайте каталог резервных копий:

```bash
cd /mnt/c/Users/OkhrimenkoDI/YandexDisk/2019-ODI/2019-OIR/00-RadioB/radiob-web
mkdir -p backups
```

Сохраните базу данных:

```bash
docker compose exec -T db pg_dump -U radiob -d radiob -Fc > backups/radiob.dump
```

Сохраните загруженные файлы:

```bash
docker compose cp app:/srv/app/uploads backups/uploads
```

Храните копию каталога `backups` на другом диске или сервере. Периодически проверяйте возможность восстановления на отдельном стенде.

## 10. Восстановление из резервной копии

Восстановление заменяет текущие данные. Перед выполнением обязательно создайте новую резервную копию и убедитесь, что выбраны правильные файлы.

Остановите веб-приложение, оставив базу запущенной:

```bash
docker compose stop app
docker compose up -d db
```

Восстановите базу:

```bash
docker compose exec -T db pg_restore -U radiob -d radiob --clean --if-exists < backups/radiob.dump
```

Запустите приложение:

```bash
docker compose up -d app
```

Загруженные файлы перед восстановлением следует возвращать только из резервной копии, соответствующей дампу базы. Не объединяйте файлы от разных дат без проверки.

## 11. Частые неисправности

### `service "app" is not running`

Сначала запустите сервис и дождитесь готовности базы:

```bash
docker compose up -d
docker compose ps
docker compose logs --tail=100 app
```

### Docker недоступен

```bash
sudo systemctl start docker
docker info
```

### Порт 8001 занят

Измените `APP_PORT` в `.env`, например:

```dotenv
APP_PORT=8002
```

Затем пересоздайте контейнер:

```bash
docker compose up -d --force-recreate app
```

Новый адрес будет `http://127.0.0.1:8002`.

### Контейнер приложения не становится healthy

```bash
docker compose ps
docker compose logs --tail=200 app
docker compose logs --tail=100 db
```

Проверьте заполнение `POSTGRES_PASSWORD` и `SESSION_SECRET` в `.env`. Пароль существующей базы нельзя произвольно менять только в `.env`: значение внутри уже созданного тома PostgreSQL останется прежним.

### Проверка применённых миграций

```bash
docker compose exec app alembic current
docker compose exec app alembic heads
```

## 12. Полезные команды

```bash
# Состояние сервисов
docker compose ps

# Запуск
docker compose up -d

# Пересборка после изменения программы
docker compose up -d --build app

# Перезапуск приложения
docker compose restart app

# Журнал приложения
docker compose logs -f app

# Проверка доступности
curl -fsS http://127.0.0.1:8001/healthz

# Остановка без удаления данных
docker compose down
```

## 13. Что хранится постоянно

Docker Compose использует именованные тома:

- `db-data` — база PostgreSQL;
- `uploads-data` — изображения и документы.

Обычная пересборка, перезапуск или `docker compose down` эти данные не удаляют. Опасны удаление томов вручную, команда `docker compose down -v` и полная очистка Docker без предварительной резервной копии.
