#!/usr/bin/env bash
# Patch stock nginx.conf in the container overlay (not a volume mount),
# then hand off to NPM's s6 /init.
#
# Why: nginx rejects duplicate real_ip_header in http_top.conf, and mounting
# the whole nginx.conf breaks forward-compat with image upgrades ($forward_host,
# [.]conf includes, etc). A one-line sed keeps the image file current.
set -euo pipefail

NGINX_CONF="/etc/nginx/nginx.conf"

if [[ -f "${NGINX_CONF}" ]] && grep -q 'real_ip_header X-Real-IP;' "${NGINX_CONF}"; then
  sed -i 's/real_ip_header X-Real-IP;/real_ip_header X-Forwarded-For;/' "${NGINX_CONF}"
  echo "❯ Patched ${NGINX_CONF}: real_ip_header -> X-Forwarded-For"
elif grep -q 'real_ip_header X-Forwarded-For;' "${NGINX_CONF}" 2>/dev/null; then
  echo "❯ real_ip_header already X-Forwarded-For (ok)"
else
  echo "❯ WARNING: could not find real_ip_header to patch in ${NGINX_CONF}" >&2
fi

exec /init
