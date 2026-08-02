FROM alpine:latest

ENV TZ=Europe/Moscow \
    CRON_SCHEDULE="0 * * * *" \
    MIRROR_URL="rsync://mirror.yandex.ru/archlinux/"

RUN apk add --no-cache \
    tzdata \
    nginx \
    rsync \
    bash \
    curl

RUN mkdir -p /opt/mirror && chown -R nginx:nginx /opt/mirror

COPY sync.sh /usr/local/bin/sync.sh
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
COPY nginx.conf /etc/nginx/nginx.conf

RUN chmod +x /usr/local/bin/sync.sh /usr/local/bin/entrypoint.sh

EXPOSE 80

HEALTHCHECK --interval=300s --timeout=5s --start-period=10s --retries=3 \
  CMD curl -f http://localhost/ || exit 1

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]