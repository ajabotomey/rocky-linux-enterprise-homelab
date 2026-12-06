# Lab 11: Disaster Recovery — Proxmox VM Backups, Snapshots & Restore Testing

## Scenario & Objective
Backups are only reliable once restoration procedures are tested under realistic failure scenarios. In this lab, I configured automated `zstd`-compressed snapshot backups across all three Rocky Linux VMs (`rocky-lab01`, `rocky-nfs01`, `rocky-idm01`) in Proxmox VE, validated crash-consistent filesystem quiescing via `qemu-guest-agent`, executed a snapshot rollback drill, and performed an isolated non-destructive `vzdump` restore test.

## Backup & Recovery Architecture
* **Backup Engine:** Proxmox VE `vzdump` in **Snapshot** mode with `ZSTD` compression
* **Guest Quiescing:** `qemu-guest-agent` active across all three nodes (`rocky-lab01`, `rocky-nfs01`, `rocky-idm01`) to freeze filesystems (`fsfreeze`) cleanly during backups
* **Retention Policy:** Automated scheduled backups with multi-day retention (`keep-last=3, keep-daily=7`)

## Recovery Drills & Validation
1. **Pre-Maintenance Snapshot Rollback:** Created a point-in-time snapshot of `rocky-lab01`, simulated accidental deletion of `/etc/httpd/conf.d/webapp.conf`, rolled back the VM state, and verified immediate HTTP `200 OK` recovery.
2. **Non-Destructive Full Backup Restore:** Restored a `vzdump` archive of `rocky-nfs01` to an isolated test VM ID (`999`) with the virtual NIC disconnected to prevent IP/Kerberos SPN collisions, booted and inspected the restored system via console (`vncproxy`), and cleanly shut down and purged the test VM (`qm destroy 999 --purge`), verified in Proxmox hypervisor task logs.
3. **Post-Recovery Fleet Audit:** Verified via Ansible and Prometheus that `qemu-guest-agent`, Apache `httpd`, LVM/XFS mounts, and Kerberized NFSv4 (`sec=krb5p`) remained healthy across all nodes.

## Troubleshooting & Operational Lessons
* **Kerberos Clock Skew & Stale NFSv4 Leases After Snapshot Rollback:** Rolling back `rocky-lab01` reverted its system clock and left a stale `sec=krb5p` session, causing `df` and `mount` on `/mnt/nfs-shared` to hang. Resolved by lazy-unmounting (`umount -l`), forcing an immediate NTP step (`chronyc -a makestep`), and restarting `gssproxy` and `rpc-gssd` (plus `nfs-server` on `rocky-nfs01`).
* **Boot Timing on Network-Isolated Restore Tests:** On restored VM `999` with its NIC disconnected, services ordered `After=network-online.target` (such as `node_exporter`) waited for NetworkManager's link timeout before becoming active.
* **Snapshots Are Not Backups:** Hypervisor snapshots reside on the same storage pool and are strictly for short-term pre-change rollbacks; separate-storage `vzdump` archives provide true disaster recovery.

## Proof of Work
* **Fleet Guest-Agent & Post-Recovery Verification:** [`verification-output.txt`](./verification-output.txt)
