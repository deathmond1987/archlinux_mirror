#!/bin/bash

COLOR_RESET="\033[0m"
COLOR_YELLOW="\033[1;33m"
COLOR_BLUE="\033[0;34m"
COLOR_RED="\033[0;31m"

log() {
    echo "[ENTRYPOINT] [$(date '+%d-%m-%Y %H:%M:%S')] $1"
}

log_config() {
    echo -e "${COLOR_YELLOW}[ENTRYPOINT] [$(date '+%d-%m-%Y %H:%M:%S')] $1${COLOR_RESET}"
}

cleanup() {
    log "Caught signal! Terminating processes..."
    kill -TERM "$CRON_PID" "$NGINX_PID" 2>/dev/null
    exit 0
}

trap cleanup SIGINT SIGTERM

CRON_ENV_FILE="/etc/cron_env"
env | grep -E '^(PATH|MIRROR_URL|RSYNC_EXCLUDES|SHELL)=' > "$CRON_ENV_FILE"

{
    cat "$CRON_ENV_FILE"
    echo "$CRON_SCHEDULE . $CRON_ENV_FILE; /usr/local/bin/sync.sh > /proc/1/fd/1 2>&1"
} | crontab -

log_config "Configured cron with schedule: $CRON_SCHEDULE"
log_config "Configured mirror URL: ${MIRROR_URL:-rsync://mirror.yandex.ru/archlinux/}"

if [ -n "$RSYNC_EXCLUDES" ]; then
    log_config "Configured excludes: $RSYNC_EXCLUDES"
else
    log_config "Configured excludes: none"
fi

log_config "Starting crond..."
# Флаг -l 2 заставляет crond писать подробные события запуска в логи
crond -l 2 &
CRON_PID=$!

log_config "Starting nginx..."
nginx -g "daemon off;" 2>&1 | while IFS= read -r line; do
    if [[ "$line" =~ ^RAW_NGINX\ ([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}:[0-9]{2}:[0-9]{2})\+[0-9]{2}:[0-9]{2}\ (.*) ]]; then
        YEAR="${BASH_REMATCH[1]}"
        MONTH="${BASH_REMATCH[2]}"
        DAY="${BASH_REMATCH[3]}"
        TIME="${BASH_REMATCH[4]}"
        REST="${BASH_REMATCH[5]}"
        echo -e "${COLOR_BLUE}[NGINX] [${DAY}-${MONTH}-${YEAR} ${TIME}] ${REST}${COLOR_RESET}"
    else
        TIMESTAMP=$(date '+%d-%m-%Y %H:%M:%S')
        CLEAN_LINE=$(echo "$line" | sed -E 's/^[0-9]{4}\/[0-9]{2}\/[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2} //')
        echo -e "${COLOR_RED}[NGINX-ERROR] [$TIMESTAMP] $CLEAN_LINE${COLOR_RESET}"
    fi
done &
NGINX_PID=$!

log_config "Starting initial repository sync..."
/usr/local/bin/sync.sh </dev/null >/proc/1/fd/1 2>&1 &

wait "$NGINX_PID"