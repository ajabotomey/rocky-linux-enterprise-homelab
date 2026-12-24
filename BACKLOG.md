# Homelab Backlog

Open items that are planned but not started.

## Proxmox migration to new hardware

- [ ] Move Proxmox and its VMs (`rocky-lab01`, `rocky-nfs01`, `rocky-idm01`, OPNsense) to a new box when one is available.
- [ ] Before moving, back up each VM with `vzdump` and confirm restores work (Lab 11).
- [ ] Copy or re-create Grafana and Prometheus data volumes on the new host.
- [ ] After the move, update IP addresses in Prometheus scrape targets, firewall rules and the README topology diagram.
- [ ] Update `proxmox-migration-checklist.md`, which still has conflicting addresses (`192.168.1.50` vs `10.0.0.10`).

## Metrics coverage for the whole lab

- [ ] Install `node_exporter` on the Pi 5, the Pi 400 and the Proxmox host.
- [ ] Add those hosts as scrape targets in `rocky-lab01`'s Prometheus, so they appear in the existing Grafana dashboards.
- [ ] Check where Alertmanager sends alerts, and confirm they reach a phone.
- [ ] Decide later whether a small Prometheus on the Pi 400 is worth it for metrics during laptop outages. Deferred until the Proxmox migration is done.
- [ ] Run this after the Proxmox migration, not before, so the scrape targets are set up once.

## Container updates

- [ ] Pin image tags in the Quadlets (Alertmanager and Loki currently use `:latest`).
- [ ] Set up Diun to report new image versions.

## Media server and NAS (future tower PC)

Depends on acquiring the tower. It is separate from the Proxmox migration, since the Proxmox VMs run on another box.

- [ ] Drive plan: 4–6 drives, minimum 4 TB each. Budget not yet set. With RAIDZ2, 4 × 4 TB gives about 8 TB usable and 6 × 4 TB gives about 16 TB usable, before ZFS overhead.
- [ ] Platform: TrueNAS on bare metal. The tower is a dedicated NAS, and the Proxmox VMs run on a separate box. Use ZFS for checksums and snapshots. Check the current TrueNAS version before installing.
- [ ] Choose the redundancy layout: RAIDZ2 or RAID6 for the main pool, so two drives can fail. RAID is not backup.
- [ ] Hosting: bare metal, not a VM, so the NAS does not depend on another hypervisor.
- [ ] Pick transcoding hardware: Intel iGPU or a recent Nvidia card, for multiple 4K streams.
- [ ] Plan network: the TL-SG108E is gigabit. Consider 2.5GbE or 10GbE later.
- [ ] Add a UPS and SMART monitoring (`smartd`) for the drives.
- [ ] Place the NAS on the SERVERS VLAN, with the same admin-block rules as the other VLANs.
- [ ] Monitor it with `node_exporter`, and add it to Uptime Kuma.
- [ ] Set up Jellyfin for the media library. Plex is the alternative.
- [ ] Use the Lab 06 and 09 NFS setup if storage is exported to other hosts.
- [ ] Keep Oracle as the off-site copy, and use the NAS as the local backup target for Proxmox `vzdump` and the Pi backups.
