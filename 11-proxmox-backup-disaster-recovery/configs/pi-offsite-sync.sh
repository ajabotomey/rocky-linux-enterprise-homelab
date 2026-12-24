#!/bin/bash
# Off-site copy for a Raspberry Pi service backup (Vaultwarden on the Pi 5, Uptime Kuma on the Pi 400).
# Usage: pi-offsite-sync.sh <service>
#   The backup directory is /home/aj/backups/<service>, and files there are named <service>-*.tar.
# Encrypts the newest archive with age while streaming it to the Oracle VM, then checks
# the SHA-256 of what arrived before renaming it into place.
# Only the PUBLIC age recipient lives on the Pi. The private key stays in Vaultwarden and on the PC.
set -euo pipefail

SERVICE="${1:?usage: $0 <service>}"
SRC_DIR="/home/aj/backups/$SERVICE"
RECIPIENT=/home/aj/backup-keys/age-recipient.txt
SSH_KEY=/home/aj/.ssh/oracle_pi_backup
REMOTE="opc@159.13.43.17"
REMOTE_DIR="/backups/pi/$SERVICE"
RETAIN_DAYS=7
SSH_OPTS=(-i "$SSH_KEY" -o BatchMode=yes -o ConnectTimeout=20)

log() { echo "$(date '+%F %T') [$SERVICE] $*"; }

remote() { ssh "${SSH_OPTS[@]}" "$REMOTE" "$@"; }

[ -s "$RECIPIENT" ] || { log "missing recipient file: $RECIPIENT"; exit 1; }
command -v age >/dev/null || { log "age is not installed"; exit 1; }

src="$(ls -1t "$SRC_DIR/$SERVICE"-*.tar 2>/dev/null | head -n 1 || true)"
[ -n "$src" ] || { log "no archive found in $SRC_DIR"; exit 1; }

name="$(basename "$src").age"
final="$REMOTE_DIR/$name"
tmp="$final.part"
local_hash="$(mktemp)"
trap 'rm -f "$local_hash"' EXIT

remote "mkdir -p '$REMOTE_DIR'" || { log "cannot reach $REMOTE"; exit 1; }

log "sending $name"

# Encrypt, hash the ciphertext on the way out, and write to a .part file on Oracle.
# The remote side returns its own hash of what it received.
remote_sum=$(age -R "$RECIPIENT" < "$src" \
    | tee >(sha256sum | cut -d' ' -f1 > "$local_hash") \
    | remote "cat > '$tmp' && sha256sum '$tmp' | cut -d' ' -f1") || {
    log "transfer failed for $name"; remote "rm -f '$tmp'" || true; exit 1; }
wait

local_sum="$(cat "$local_hash")"
if [ -z "$local_sum" ] || [ "$local_sum" != "$remote_sum" ]; then
    log "CHECKSUM MISMATCH for $name, discarding"
    remote "rm -f '$tmp'" || true
    exit 1
fi

remote "mv '$tmp' '$final'"
log "ok $name"

# Tell Uptime Kuma the sync worked. A missing push makes Kuma alert.
# The push URL lives in a private file on the Pi, not in this repo.
PUSH_FILE="/home/aj/backup-keys/kuma-push-$SERVICE.url"
if [ -s "$PUSH_FILE" ]; then
    curl -fsS -m 10 --retry 2 "$(cat "$PUSH_FILE")?status=up&msg=ok&ping=" >/dev/null \
        || log "Kuma push failed (sync itself succeeded)"
fi

# Retention on the Oracle side: remove archives older than RETAIN_DAYS, plus stale .part files.
remote "find '$REMOTE_DIR' -maxdepth 1 -type f \( -name '*.age' -o -name '*.part' \) -mtime +$RETAIN_DAYS -print -delete" \
    || log "retention cleanup failed"
