# Proxmox Migration Checklist: Laptop to Dedicated Machine

Use this when moving the Proxmox host off the laptop. Work top to bottom. Do not wipe the laptop until every step in "Verify" passes.

Placeholders:
- `<PVE_IP>`: Proxmox management IP (planned: `192.168.1.50`)
- `<BACKUP_DISK>`: external USB disk or NAS path used for `vzdump` output

## 1. Before you start

- [ ] Note every guest on the laptop: `qm list` and `pct list`. Record VMID, name, and whether it starts on boot.
- [ ] Note the current host config: `hostname`, `ip -br addr`, `cat /etc/network/interfaces`, `cat /etc/hosts`.
- [ ] Confirm the laptop is on AC power and the battery is healthy (see the battery check in the earlier notes).
- [ ] Confirm the latest backups of the Pis and Oracle hub are current. These are separate from the Proxmox migration, but a bad day should not leave you with stale copies.
- [ ] Do not copy the age private key to the new machine or to any Proxmox backup. Restores that need it are done from the PC.

## 2. Prepare the new machine

- [ ] BIOS: enable "Restore on AC Power Loss" (or "Power on after power loss") so it boots after an outage.
- [ ] BIOS: disable sleep and any deep power-saving states that could stop the host from responding.
- [ ] Wired Ethernet only for the Proxmox management interface. No Wi-Fi bridging.
- [ ] Download the Proxmox VE ISO, verify its SHA256 against the published checksum, and write it with Rufus (DD mode) or balenaEtcher.
- [ ] Install Proxmox VE. Use hostname `pve` (or your chosen name) and set a static IP of `<PVE_IP>`.
- [ ] Set the network config to match the laptop's bridge (`vmbr0`) so guests keep their addresses.
- [ ] Remove or disable the enterprise repo and add the no-subscription repo, then run `apt update && apt full-upgrade`.
- [ ] Confirm the Proxmox web UI loads at `https://<PVE_IP>:8006` from the LAN.

## 3. Back up from the laptop

- [ ] Mount `<BACKUP_DISK>` on the laptop's Proxmox host.
- [ ] Back up every guest. Stop-mode is safest for the migration:
  ```
  vzdump <VMID> --storage <BACKUP_STORAGE> --mode stop --compress zstd
  ```
- [ ] Copy the Proxmox config so you can recreate guest settings if needed:
  ```
  cp -a /etc/pve /<BACKUP_DISK>/pve-config-backup
  cp /etc/network/interfaces /etc/hosts /etc/fstab /<BACKUP_DISK>/pve-config-backup/
  ```
- [ ] Record the backup file names and sizes. Check each archive is non-zero and readable (`tar -tf` on a `.tar.zst` may need `zstd -dc`).
- [ ] Copy the backups to a second location if you have one (NAS or Oracle hub). Do not copy them into the repo.

## 4. Install and restore on the new machine

- [ ] Copy the backup files to the new machine's storage.
- [ ] Restore one guest first, the least critical one, and start it:
  ```
  qmrestore <BACKUP_FILE> <VMID> --storage <TARGET_STORAGE>
  pct restore <CTID> <BACKUP_FILE> --storage <TARGET_STORAGE>
  ```
- [ ] Confirm the restored guest boots, has the right IP, and its services respond.
- [ ] Restore the rest one at a time, checking each before starting the next.
- [ ] Set each guest's "Start at boot" option to match the laptop.
- [ ] Recreate any storage definitions the guests depend on (`/etc/pve/storage.cfg`).

## 5. Update the network and automation

- [ ] Confirm the WireGuard route for `192.168.1.0/24` still reaches `<PVE_IP>` from rocky-lab01.
- [ ] Update `07-ansible-automation/inventory.ini` if the Proxmox host's IP or name changed, then run a check-mode run:
  ```
  ansible-playbook site-baseline.yml --check
  ```
- [ ] Update any monitoring or backup jobs that point at the old laptop (Uptime Kuma monitors, the off-site sync scripts in `11-proxmox-backup-disaster-recovery`, and the Prometheus targets in `10-central-observability-prometheus-grafana`).
- [ ] Check the firewall rules on the new host (`ufw` or the Proxmox firewall) match what the laptop had.

## 6. Verify (required before retiring the laptop)

- [ ] Every guest from section 1 is running on the new machine.
- [ ] Each guest's services respond from the LAN and over WireGuard.
- [ ] Monitoring shows the guests as up.
- [ ] A new `vzdump` backup from the new machine completes and restores in a test.
- [ ] Reboot the new machine once with the power cable pulled and confirm it comes back up with all guests and the IP intact.
- [ ] Keep the laptop unwiped for at least one week of normal use after cutover, in case something needs the old backup.

## 7. Cutover and clean-up

- [ ] Shut down the laptop's guests and host after the verify list passes.
- [ ] Do not delete the laptop's Proxmox install until the one-week window ends.
- [ ] Wipe the laptop only after you are confident no data remains that you need. Note the date in your homelab notes.
- [ ] Update the root `README.md` and any lab that names the laptop as the Proxmox host.

## 8. Power and remote access after the move

- [ ] Set up the UPS (NUT) on the new Proxmox host once the UPS is bought, so the host shuts down cleanly on battery.
- [ ] If you add a JetKVM or similar, plug it into the new host and confirm the console shows the Proxmox boot screen and accepts keyboard input.

## Rollback

If a guest or the host fails verification before the laptop is wiped:

1. Stop the failing guest on the new host.
2. Start the same guest on the laptop, which should still have its disks until section 7.
3. Fix the issue on the new host, then repeat section 4 for that guest.

Do not wipe the laptop until section 6 passes.
