#!/usr/bin/env bash
# Nightly logical backup with integrity check and 14-day retention.
# Credentials come from ~/.my.cnf (never put passwords in this script).
set -euo pipefail

DB="${DB_NAME:-ngo_registry}"
DEST="${BACKUP_DIR:-./backups}"
KEEP_DAYS="${KEEP_DAYS:-14}"
STAMP="$(date +%Y%m%d_%H%M%S)"
FILE="${DEST}/${DB}_${STAMP}.sql.gz"

mkdir -p "$DEST"
mysqldump --single-transaction --routines --triggers --events "$DB" | gzip -9 > "$FILE"

gzip -t "$FILE"                                   # fail loudly if the archive is corrupt
echo "OK  $(basename "$FILE")  $(du -h "$FILE" | cut -f1)"

find "$DEST" -name "${DB}_*.sql.gz" -mtime +"$KEEP_DAYS" -delete
