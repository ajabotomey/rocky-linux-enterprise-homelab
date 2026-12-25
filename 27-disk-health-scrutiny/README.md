# Lab 27: Disk Health Monitoring (SMART)

## Scenario & Objective
The Proxmox host's `sda` (931.5 GB `ST1000LM024`) holds the boot disk, swap, root and the LVM thin pool that runs every VM. Its overall SMART status still says PASSED, but its attributes show errors. This lab makes disk health visible and alerting, so a failing disk is caught before the VMs lose data.

Current reading (2026-12-25): `sda` has 1397 `Reported_Uncorrect` errors, 1 `Current_Pending_Sector`, and 0 `Reallocated_Sector_Ct`. `sdb` has no bad sectors. Both are reported by the iPad wall monitor (Lab 26), whose tile adds the three counts together (1398 for `sda`).

## Architecture
```
Proxmox host 192.168.1.50
  smartctl_exporter :9633  (systemd, runs as root for smartctl)
        |
        v
rocky-lab01 Prometheus :9091  (job proxmox_smart, 15 s)
        |-- alert rules (disk-alert-rules.yml) -> Alertmanager :9093 -> Telegram
        |-- /prom/ query via Pi 400 nginx -> iPad wall monitor (Lab 26 disk tiles)
        `-- Scrutiny (planned, rootless Quadlet on rocky-lab01, web :6060)
```

### Metrics used
Checked against `smartctl_exporter` v0.15.0:
- `smartctl_device_smart_status{device="sda"}`: overall health, 1 = PASSED, 0 = FAILED.
- `smartctl_device_attribute{attribute_name="...", attribute_value_type="raw", device="sda"}`: per-attribute raw values.

### Alert rules
| Alert | Condition | For | Severity |
|-------|-----------|-----|----------|
| `DiskPendingSectors` | `Current_Pending_Sector` > 0 | 1h | critical |
| `DiskReportedUncorrectable` | `Reported_Uncorrect` > 0 | 1h | critical |
| `DiskReallocatedSectors` | `Reallocated_Sector_Ct` > 0 | 1h | warning |
| `SmartStatusFailed` | overall SMART status == 0 | 5m | critical |

`Reported_Uncorrect` does not reset, so `DiskReportedUncorrectable` stays firing until the drive is replaced or the rule is silenced. This is expected for `sda`.

## Implementation Summary
1. **Exporter (Proxmox host):** install `smartctl_exporter` v0.15.0 to `/usr/local/bin/smartctl_exporter`, then install `smartctl-exporter.service` and run `systemctl enable --now smartctl-exporter`. Check with `curl -s http://192.168.1.50:9633/metrics | grep -c smartctl_device`.
2. **Scrape job (rocky-lab01):** add `prometheus-smartctl-job.yml` under `scrape_configs`. Check with `promtool check config`.
3. **Alert rules (rocky-lab01):** copy `disk-alert-rules.yml` to `/home/aj/observability/prometheus/config/`. Use the absolute `/etc/prometheus/...` path in `rule_files`, since a relative entry failed earlier. Run `promtool check rules`, then restart Prometheus. Check the rules API for 4 `disk_health_alerts` rules.
4. **Scrutiny (optional, not started):** see the section below.

### Scrutiny (planned)
Scrutiny adds a SMART history dashboard and Telegram notifications. It is a second view of the same data, so the alerts above stay the primary signal.
- Image: `ghcr.io/analogj/scrutiny:master-omnibus` (web + InfluxDB in one container), web port 6060.
- Notifications use shoutrrr format: `telegram://BOT_TOKEN@telegram?channels=CHAT_ID`. Same bot as Uptime Kuma and Alertmanager.
- Not verified: the env var names `SCRUTINY_WEB_LISTEN_PORT` and `SCRUTINY_NOTIFY_URLS`. Check them against the upstream docs before starting.
- Scrutiny's collector needs access to the disks. It is not yet decided whether it runs on the Proxmox host or in the container with the disks passed through. Settle this before starting.
- Do not start it without the owner's go-ahead.

## Problems Hit and Fixes
- SMART overall status can say PASSED while attribute counts are non-zero. Alert on attributes, not only on the overall status.
- A Prometheus `rule_files` entry must be an absolute path inside the container, or the reload fails.

## Proof of Work
| File | Where it goes | Status |
|------|---------------|--------|
| `configs/smartctl-exporter.service` | Proxmox host, `/etc/systemd/system/` | Installed, enabled, running |
| `configs/prometheus-smartctl-job.yml` | `scrape_configs` in `prometheus.yml` on `rocky-lab01` | Live, target up |
| `configs/disk-alert-rules.yml` | `rule_files` in `prometheus.yml` on `rocky-lab01` | Live, 4 rules loaded |
| `configs/scrutiny.container` | `~/.config/containers/systemd/` on `rocky-lab01` | Written, not started |
| `configs/scrutiny.env.example` | Copy to `~/scrutiny/scrutiny.env` on `rocky-lab01`, mode 600 | Template only. The filled-in file is on the host and not in git |

[`verification-output.txt`](./verification-output.txt): exporter service and version, the `sda` SMART attributes, the scrape target and the loaded alert rules.

## Follow-Ups
- `sda`: run `smartctl -l error /dev/sda` and `journalctl -k | grep -i 'I/O error'` on the Proxmox host, then record the result here.
- Replace `sda`. The SSD replacement is a longer-term item, and the nightly backup should move to `backup` storage first.
- `sdb` is unmounted NTFS and is not used. Do not format or mount it without a decision.
- Proxmox backup job still writes to `local`, which sits on `sda`. Its change to `backup` (CIFS on `192.168.1.240`) is approved but not yet applied.
