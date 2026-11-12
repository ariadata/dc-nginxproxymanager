#!/usr/bin/env bash
# Prune certbot leftover keys/ + csr/ under a letsencrypt directory.
# Keeps: live/, archive/, renewal/, accounts/, credentials/, renewal-hooks/
#
# Default: ./letsencrypt next to this script.
#
# Usage:
#   bash prune-letsencrypt.sh
#   bash prune-letsencrypt.sh --dry-run
#   bash prune-letsencrypt.sh /other/path/letsencrypt [--dry-run]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
DRY_RUN=0
LE_DIR=""

for arg in "$@"; do
  case "${arg}" in
    --dry-run|-n) DRY_RUN=1 ;;
    -h|--help)
      sed -n '2,14p' "$0"
      exit 0
      ;;
    *)
      if [[ -n "${LE_DIR}" ]]; then
        echo "ERROR: unexpected argument: ${arg}" >&2
        exit 1
      fi
      LE_DIR="${arg}"
      ;;
  esac
done

# Default: letsencrypt beside this script
if [[ -z "${LE_DIR}" ]]; then
  LE_DIR="${ROOT}/letsencrypt"
fi

if [[ ! -d "${LE_DIR}" ]]; then
  echo "ERROR: not a directory: ${LE_DIR}" >&2
  exit 1
fi

LE_DIR="$(cd "${LE_DIR}" && pwd)"

# Sanity: look like a certbot/NPM letsencrypt tree
if [[ ! -d "${LE_DIR}/live" && ! -d "${LE_DIR}/accounts" ]]; then
  echo "ERROR: ${LE_DIR} does not look like a letsencrypt dir (no live/ or accounts/)." >&2
  exit 1
fi

count_entries() {
  local d="$1"
  if [[ -d "${d}" ]]; then
    find "${d}" -mindepth 1 -maxdepth 1 | wc -l
  else
    echo 0
  fi
}

keys_n="$(count_entries "${LE_DIR}/keys")"
csr_n="$(count_entries "${LE_DIR}/csr")"
live_n="$(count_entries "${LE_DIR}/live")"
archive_n="$(count_entries "${LE_DIR}/archive")"
renewal_n="$(count_entries "${LE_DIR}/renewal")"

echo "Target : ${LE_DIR}"
echo "live   : ${live_n}"
echo "archive: ${archive_n}"
echo "renewal: ${renewal_n}"
echo "keys   : ${keys_n}  (will prune)"
echo "csr    : ${csr_n}  (will prune)"
echo

if [[ "${keys_n}" -eq 0 && "${csr_n}" -eq 0 ]]; then
  echo "Nothing to prune."
  exit 0
fi

if [[ "${DRY_RUN}" -eq 1 ]]; then
  echo "[dry-run] Would backup then empty keys/ and csr/ (dirs kept)."
  du -sh "${LE_DIR}/keys" "${LE_DIR}/csr" 2>/dev/null || true
  exit 0
fi

BACKUP_DIR="$(dirname "${LE_DIR}")"
BACKUP_NAME="letsencrypt-keys-csr-backup-$(date +%Y%m%d-%H%M%S).tgz"
BACKUP_PATH="${BACKUP_DIR}/${BACKUP_NAME}"

echo "Backing up keys/ + csr/ -> ${BACKUP_PATH}"
tar -C "${LE_DIR}" -czf "${BACKUP_PATH}" \
  $( [[ -d "${LE_DIR}/keys" ]] && echo keys ) \
  $( [[ -d "${LE_DIR}/csr" ]] && echo csr )

echo "Removing contents of keys/ and csr/ ..."
rm -rf "${LE_DIR}/keys" "${LE_DIR}/csr"
mkdir -p "${LE_DIR}/keys" "${LE_DIR}/csr"

echo
echo "Done."
echo "  kept dirs empty: keys/ csr/"
echo "  backup: ${BACKUP_PATH}"
echo "  size now:"
du -sh "${LE_DIR}" "${LE_DIR}/keys" "${LE_DIR}/csr" 2>/dev/null || true
