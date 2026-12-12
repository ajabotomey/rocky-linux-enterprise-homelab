#!/bin/bash
# Nightly off-site copy of the newest vzdump archive per VM.
# Each archive is age-encrypted while streaming to the Oracle VM, so no plaintext
# or ciphertext copy is written to local disk.
# Only the PUBLIC age recipient lives on this host. The private key is kept off Proxmox.
set -euo pipefail

DUMP_DIR=/var/lib/vz/dump
VMIDS="9001 9002 9003"              # 9000 (golden template) is deliberately excluded
RECIPIENT=/root/backup-keys/age-recipient.txt
SSH_KEY=/root/.ssh/oracle_backup
REMOTE="opc@159.13.43.17"
REMOTE_DIR=/backups/proxmox
RETAIN_DAYS=7
# ConnectionAttempts retries transient connect/banner failures (seen 2026-12-11 05:30 AEST).
# ServerAlive* drops a stalled multi-GB transfer instead of hanging the timer forever.
SSH_OPTS=(-i "$SSH_KEY" -o BatchMode=yes -o ConnectTimeout=20 -o ConnectionAttempts=3 -o ServerAliveInterval=15 -o ServerAliveCountMax=4)

log() { echo "$(date '+%F %T') $*"; }

remote() { ssh "${SSH_OPTS[@]}" "$REMOTE" "$@"; }

# One lock so a slow run cannot overlap the next timer firing.
exec 9>/run/offsite-sync.lock
flock -n 9 || { log "previous run still active, exiting"; exit 1; }

[ -s "$RECIPIENT" ] || { log "missing recipient file: $RECIPIENT"; exit 1; }
command -v age >/dev/null || { log "age is not installed"; exit 1; }

send_one() {
    local src="$1" name final tmp local_hash local_sum remote_sum
    name="$(basename "$src").age"
    final="$REMOTE_DIR/$name"
    tmp="$final.part"
    local_hash="$(mktemp)"

    log "sending $name"

    # Encrypt, hash the ciphertext on the way out, and write to a .part file on Oracle.
    # The remote side returns its own hash of what it received.
    remote_sum=$(age -R "$RECIPIENT" < "$src" \
        | tee >(sha256sum | cut -d' ' -f1 > "$local_hash") \
        | remote "cat > '$tmp' && sha256sum '$tmp' | cut -d' ' -f1") || {
        log "transfer failed for $name"; rm -f "$local_hash"; return 1; }
    wait

    local_sum="$(cat "$local_hash")"
    rm -f "$local_hash"

    if [ -z "$local_sum" ] || [ "$local_sum" != "$remote_sum" ]; then
        log "CHECKSUM MISMATCH for $name, discarding"
        remote "rm -f '$tmp'" || true
        return 1
    fi

    remote "mv '$tmp' '$final'" || { log "could not finalise $name"; return 1; }
    log "ok $name"
}

remote "mkdir -p '$REMOTE_DIR'" || { log "cannot reach $REMOTE"; exit 1; }

failures=0
for vmid in $VMIDS; do
    src="$(ls -1t "$DUMP_DIR"/vzdump-qemu-"$vmid"-*.vma.zst 2>/dev/null | head -n 1 || true)"
    if [ -z "$src" ]; then
        log "no archive found for VMID $vmid"
        failures=$((failures + 1))
        continue
    fi
    if ! send_one "$src"; then
        failures=$((failures + 1))
    fi
done

# Retention on the Oracle side: remove anything older than RETAIN_DAYS, plus stale .part files.
remote "find '$REMOTE_DIR' -maxdepth 1 -type f \( -name '*.age' -o -name '*.part' \) -mtime +$RETAIN_DAYS -print -delete" \
    || log "retention cleanup failed"

if [ "$failures" -gt 0 ]; then
    log "finished with $failures failure(s)"
    exit 1
fi
log "finished OK"
