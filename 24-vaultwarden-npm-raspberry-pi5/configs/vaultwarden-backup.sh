#!/bin/sh
# Exports the Vaultwarden data volume to a dated tar, keeping the newest 7.
# Vaultwarden is stopped during the export so the SQLite database is not copied mid-write.
# The EXIT trap restarts it even if the export fails.
set -eu

BACKUP_DIR="$HOME/backups/vaultwarden"
KEEP=7
STAMP=$(date +%Y%m%d-%H%M%S)
OUT="$BACKUP_DIR/vaultwarden-$STAMP.tar"

mkdir -p "$BACKUP_DIR"

systemctl --user stop vaultwarden
trap 'systemctl --user start vaultwarden' EXIT

podman volume export vaultwarden-data --output "$OUT"

ls -1t "$BACKUP_DIR"/vaultwarden-*.tar | tail -n +$((KEEP + 1)) | xargs -r rm --
