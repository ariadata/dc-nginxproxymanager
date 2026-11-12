#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "${ROOT}"

TEMP_DIR="/tmp/downloads_geoip2_$$"
DESTINATION_DIR="./configs/geoip2"

URLS=(
  "https://git.io/GeoLite2-ASN.mmdb"
  "https://git.io/GeoLite2-City.mmdb"
  "https://git.io/GeoLite2-Country.mmdb"
)

cleanup() { rm -rf "${TEMP_DIR}"; }
trap cleanup EXIT

mkdir -p "${TEMP_DIR}" "${DESTINATION_DIR}"
echo "Downloading GeoLite2 databases..."

for url in "${URLS[@]}"; do
  filename="$(basename "${url}")"
  echo "  -> ${filename}"
  wget -q --show-progress -O "${TEMP_DIR}/${filename}" "${url}"
done

mv "${TEMP_DIR}"/* "${DESTINATION_DIR}/"
echo "Done:"
ls -lh "${DESTINATION_DIR}"/*.mmdb
