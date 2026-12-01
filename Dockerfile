FROM nginxinc/nginx-unprivileged:alpine

# Parche de seguridad: corrige CVE-2026-111497 en brotli-libs (1.2.1-r0).
USER root
RUN apk upgrade --no-cache brotli-libs
USER 101

COPY default.conf /etc/nginx/conf.d/default.conf
COPY index.html /usr/share/nginx/html/index.html
