#!/bin/sh
# Exports the RackPeek config volume to a dated tar, keeping the newest 7.
# Off-site copy: pi-offsite-sync@rackpeek.timer (04:30), which picks up rackpeek-*.tar from this directory.
# RackPeek is not stopped: config.yaml changes only when edited by hand in the UI.
set -eu

BACKUP_DIR="$HOME/backups/rackpeek"
KEEP=7
STAMP=$(date +%Y%m%d-%H%M%S)
OUT="$BACKUP_DIR/rackpeek-$STAMP.tar"

mkdir -p "$BACKUP_DIR"

podman volume export rackpeek-config --output "$OUT"

ls -1t "$BACKUP_DIR"/rackpeek-*.tar | tail -n +$((KEEP + 1)) | xargs -r rm --
