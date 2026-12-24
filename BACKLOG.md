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

## Host security alerting (Wazuh removed)

Decision: no Wazuh box, and the Wazuh lab folder (`27-log-analysis-failed-logins`) has been removed. Lab 15 (auditd, Fail2ban, AIDE) covers the three Rocky VMs. Gaps below.

- [ ] AIDE alerting: `aide-check.service` is a oneshot unit that runs daily. Its output reaches Loki through the journal, but nothing alerts on it. Proposed rule in `14-incident-alerting-alertmanager/configs/alert-rules.yml`, to verify on a test change before relying on it:
  ```yaml
  - alert: AideIntegrityCheckFailed
    expr: node_systemd_unit_state{name="aide-check.service",state="failed"} == 1
    for: 30s
    labels:
      severity: critical
    annotations:
      summary: "AIDE check failed or found changes on {{ $labels.instance }}"
      description: "aide-check.service is in a failed state on {{ $labels.instance }}. Check the journal for the AIDE report."
  ```
  `SystemdUnitFailed` already fires on this unit, so this rule only gives a clearer alert name. Confirm the node_exporter systemd collector is enabled first.
- [ ] Verify that AIDE exits non-zero when it finds changes. Test by touching a monitored file, then running the check by hand.
- [ ] auditd logs are not shipped anywhere. Promtail only scrapes the systemd journal (`promtail-config.yml`), and auditd writes to `/var/log/audit/audit.log`. Add a Promtail scrape for that file, or route audit records to the journal.
- [ ] Fail2ban only covers sshd. Decide whether that is enough.
- [ ] Host security coverage gap: the Pi 5, Pi 400, Proxmox host and OPNsense have no auditd, Fail2ban or AIDE. Revisit if this needs a central view.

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
