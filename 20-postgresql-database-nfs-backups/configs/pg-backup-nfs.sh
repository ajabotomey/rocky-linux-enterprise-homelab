#!/bin/bash
set -euo pipefail

BACKUP_DIR="/mnt/nfs-shared/pg-backups"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_FILE="${BACKUP_DIR}/enterprise_db_${TIMESTAMP}.sql.gz"

kinit -k
mkdir -p "${BACKUP_DIR}"
sudo -u postgres pg_dump -Fc enterprise_db | gzip > "${BACKUP_FILE}"

if [ ! -s "${BACKUP_FILE}" ]; then
  echo "ERROR: Backup file ${BACKUP_FILE} is empty!" >&2
  exit 1
fi

find "${BACKUP_DIR}" -type f -name "enterprise_db_*.sql.gz" -mtime +7 -delete
echo "Backup succeeded: ${BACKUP_FILE} ($(du -h "${BACKUP_FILE}" | cut -f1))"
