#!/bin/sh
# Откат контура на предыдущую версию.
# Каждая версия остаётся на машине как локальный образ brinkhold:<sha>,
# поэтому откат — это повторный запуск compose с тегом предыдущего коммита.
#
# Использование:
#   APP_VERSION_PREV=<sha> APP_TOKEN_STAGING=... ./deploy/rollback.sh staging
#   APP_VERSION_PREV=<sha> APP_TOKEN_PRODUCTION=... ./deploy/rollback.sh production
#
# Если APP_VERSION_PREV не задан, берётся предыдущий коммит из git-истории.
set -eu
ENV="${1:?staging|production}"
HERE="$(cd "$(dirname "$0")" && pwd)"
if [ -z "${APP_VERSION_PREV:-}" ]; then
  APP_VERSION_PREV="$(git -C "$HERE/.." rev-parse --short=8 HEAD~1)"
fi
echo "Откат $ENV на версию $APP_VERSION_PREV"
if [ "$ENV" = "staging" ]; then
  COMPOSE=docker-compose.staging.yml
  : "${APP_TOKEN_STAGING:?нужен токен staging}"
else
  COMPOSE=docker-compose.production.yml
  : "${APP_TOKEN_PRODUCTION:?нужен токен production}"
fi
docker image inspect "brinkhold:$APP_VERSION_PREV" >/dev/null 2>&1 \
  || { echo "Образ brinkhold:$APP_VERSION_PREV не найден локально (docker images brinkhold)"; exit 1; }
APP_VERSION="$APP_VERSION_PREV" docker compose -f "$HERE/../$COMPOSE" up -d
PORT=$([ "$ENV" = staging ] && echo 8081 || echo 8082)
echo "Откат завершён. Проверка: curl http://localhost:$PORT/version"
