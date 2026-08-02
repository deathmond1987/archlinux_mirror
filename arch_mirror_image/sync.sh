#!/bin/bash

COLOR_GREEN=$'\033[0;32m'
COLOR_RESET=$'\033[0m'

TARGET_MIRROR="${MIRROR_URL:-rsync://mirror.yandex.ru/archlinux/}"
DEST_DIR="/opt/mirror/"

log() {
    printf "%s[SYNC] [%s] %s%s\n" "$COLOR_GREEN" "$(date '+%d-%m-%Y %H:%M:%S')" "$1" "$COLOR_RESET"
}

EXCLUDE_ARGS=""
if [ -n "$RSYNC_EXCLUDES" ]; then
    set -f
    for item in $RSYNC_EXCLUDES; do
        if [[ "$item" == --exclude=* ]]; then
            EXCLUDE_ARGS="$EXCLUDE_ARGS $item"
        else
            EXCLUDE_ARGS="$EXCLUDE_ARGS --exclude=$item"
        fi
    done
    set +f
fi

log "Syncing from ${TARGET_MIRROR} to ${DEST_DIR}..."
[ -n "$EXCLUDE_ARGS" ] && log "Excludes applied:${EXCLUDE_ARGS}"

rsync -rtlH -v \
    --outbuf=L \
    --delete-after \
    --delay-updates \
    $EXCLUDE_ARGS \
    "${TARGET_MIRROR}" \
    "${DEST_DIR}" 2>&1 | while IFS= read -r line; do
        printf "%s[RSYNC] [%s] %s%s\n" "$COLOR_GREEN" "$(date '+%d-%m-%Y %H:%M:%S')" "$line" "$COLOR_RESET"
    done

EXIT_CODE=${PIPESTATUS[0]}

if [ $EXIT_CODE -eq 0 ]; then
    log "Sync completed successfully."
else
    log "Sync failed with exit code: $EXIT_CODE"
fi