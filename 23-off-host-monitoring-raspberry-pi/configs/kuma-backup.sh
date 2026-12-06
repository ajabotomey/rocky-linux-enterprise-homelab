#!/bin/sh
# Exports the Uptime Kuma data volume to a dated tar, keeping the newest 7.
# Kuma is stopped during the export so the SQLite database is not copied mid-write.
# The EXIT trap restarts Kuma even if the export fails.
set -eu

BACKUP_DIR="$HOME/backups/uptime-kuma"
KEEP=7
STAMP=$(date +%Y%m%d-%H%M%S)
OUT="$BACKUP_DIR/uptime-kuma-$STAMP.tar"

mkdir -p "$BACKUP_DIR"

systemctl --user stop uptime-kuma
trap 'systemctl --user start uptime-kuma' EXIT

podman volume export uptime-kuma-data --output "$OUT"

ls -1t "$BACKUP_DIR"/uptime-kuma-*.tar | tail -n +$((KEEP + 1)) | xargs -r rm --
