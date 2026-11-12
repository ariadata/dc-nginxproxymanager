#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "${ROOT}"

echo "Creating folder structure..."
mkdir -p data letsencrypt

# These paths are bind-mounted from configs/ — leftovers under data/nginx/
# would be shadowed in the container and confuse host-side layout.
STASH=""
for name in custom geoip2; do
  src="data/nginx/${name}"
  if [[ -e "${src}" ]]; then
    if [[ -z "${STASH}" ]]; then
      STASH="._migrated-data-nginx-$(date +%Y%m%d-%H%M%S)"
      mkdir -p "${STASH}"
    fi
    echo "Moving ${src} -> ${STASH}/${name}"
    mv "${src}" "${STASH}/${name}"
  fi
done
if [[ -n "${STASH}" ]]; then
  echo "Stashed under ./${STASH} (safe to review/delete later)."
fi

if ! chown -R "${UID:-1000}:${GID:-1000}" . 2>/dev/null; then
  echo "WARNING: chown failed (paths may be owned by root)."
  echo "  Fix once when you have privileges, then re-run init:"
  echo "    sudo chown -R ${UID:-1000}:${GID:-1000} ."
  echo "    bash init.sh"
fi

if [[ ! -f configs/geoip2/GeoLite2-Country.mmdb ]]; then
  echo "Downloading GeoLite2 databases..."
  bash ./update-geolite-db.sh
else
  echo "GeoLite2 DBs already present."
fi

echo
echo "Done. Next:"
echo "  docker compose up -d"
echo "  Admin: http://YOUR-IP:8181"
echo "  (optional shared network: create nginx-proxy-manager + uncomment networks in compose)"
