# Lab 27: Disk Health Monitoring (SMART)

## Scenario & Objective
The Proxmox host's `sda` (931.5 GB `ST1000LM024`) holds the boot disk, swap, root and the LVM thin pool that runs every VM. Its overall SMART status still says PASSED, but its attributes show errors. This lab makes disk health visible and alerting, so a failing disk is caught before the VMs lose data.

Current reading (2026-12-25): `sda` has 1397 `Reported_Uncorrect` errors, 1 `Current_Pending_Sector`, and 0 `Reallocated_Sector_Ct`. `sdb` has no bad sectors. Both are reported by the iPad wall monitor (Lab 26), whose tile adds the three counts together (1398 for `sda`).

## Architecture
```
Proxmox host 192.168.1.50
  smartctl_exporter :9633  (systemd, runs as root for smartctl)
  scrutiny-collector.timer (every 15 min, root, runs smartctl)
        |                         |
        v                         v
rocky-lab01 Prometheus :9091    Scrutiny hub :6060 (rootless Quadlet, web + InfluxDB)
  (job proxmox_smart, 15 s)       ^ collector POSTs to 192.168.1.166:6060
        |-- alert rules (disk-alert-rules.yml) -> Alertmanager :9093 -> Telegram
        |-- /prom/ query via Pi 400 nginx -> iPad wall monitor (Lab 26 disk tiles)
        `-- Scrutiny notifications -> Telegram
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
4. **Scrutiny hub (rocky-lab01):** see the Scrutiny section below. Running.
5. **Scrutiny collector (Proxmox host):** install `scrutiny-collector-metrics` v0.11.0 to `/usr/local/bin/`, copy `scrutiny-collector.service` and `scrutiny-collector.timer` to `/etc/systemd/system/`, run `systemctl daemon-reload`, then `systemctl enable --now scrutiny-collector.timer`. Running.

### Scrutiny
Scrutiny adds a SMART history dashboard and Telegram notifications. It is a second view of the same data, so the Prometheus alerts above stay the primary signal.
- **Hub:** `ghcr.io/analogj/scrutiny:v0.11.0-omnibus` (web + InfluxDB on rocky-lab01), web port 6060. Pinned to v0.11.0 to match the collector. The hub was first run on `master-omnibus` (dev-0.8.2), and that version mismatch was fixed by the pin. The web-only `master-web` image was tried and failed: it expects a separate InfluxDB on `localhost:8086`, and none is running.
- **Collector:** runs on the Proxmox host as root, because `sda` is physically in that host and a rootless container on rocky-lab01 cannot read its SMART data. It posts to `http://192.168.1.166:6060` (`scrutiny-collector-metrics run --api-endpoint`, per upstream [INSTALL_HUB_SPOKE.md](https://github.com/AnalogJ/scrutiny/blob/master/docs/INSTALL_HUB_SPOKE.md)).
- **Notifications:** shoutrrr format, `telegram://BOT_TOKEN@telegram?channels=CHAT_ID`. Same bot as Uptime Kuma and Alertmanager. The token and chat ID live in the host's config, not in git.
- **Config:** the hub reads `scrutiny.yaml`. It logged defaults until that file was created from the env values. The env var names `SCRUTINY_WEB_LISTEN_PORT` and `SCRUTINY_NOTIFY_URLS` were not confirmed upstream, so the `scrutiny.yaml` keys are the ones that count.
- Do not start a second hub or move the collector without a new decision.

## Problems Hit and Fixes
- SMART overall status can say PASSED while attribute counts are non-zero. Alert on attributes, not only on the overall status.
- A Prometheus `rule_files` entry must be an absolute path inside the container, or the reload fails.
- The first collector run failed with `no route to host` to `192.168.1.166:6060`. The hub was listening, but firewalld did not list the port. Fixed with a permanent rich rule that accepts TCP 6060 from `192.168.1.50/32` only. A browser on the PC (`192.168.1.240`) cannot reach the hub on that port, which is intended until a second rule is approved.
- Scrutiny notifications labelled `sdb` (`ScrutinyFailure`) arrived at the 20:05, 20:20 and 20:35 collector runs. `sdb`'s own SMART data is clean. The journal shows the collector logging exit code 64 on `sda` just before it processes `sdb`, so the alert most likely belongs to `sda`. Attribution is not yet confirmed in the hub UI (see Follow-Ups).

## Proof of Work
| File | Where it goes | Status |
|------|---------------|--------|
| `configs/smartctl-exporter.service` | Proxmox host, `/etc/systemd/system/` | Installed, enabled, running |
| `configs/prometheus-smartctl-job.yml` | `scrape_configs` in `prometheus.yml` on `rocky-lab01` | Live, target up |
| `configs/disk-alert-rules.yml` | `rule_files` in `prometheus.yml` on `rocky-lab01` | Live, 4 rules loaded |
| `configs/scrutiny.container` | `~/.config/containers/systemd/` on `rocky-lab01` | Running, `v0.11.0-omnibus` |
| `configs/scrutiny.env.example` | Copy to `~/scrutiny/scrutiny.env` on `rocky-lab01`, mode 600 | Template only. The filled-in file is on the host and not in git |
| `configs/scrutiny-collector.service` | `/etc/systemd/system/` on the Proxmox host | Installed, runs on each timer tick |
| `configs/scrutiny-collector.timer` | `/etc/systemd/system/` on the Proxmox host | Enabled, every 15 min |

[`verification-output.txt`](./verification-output.txt): exporter service and version, the `sda` SMART attributes, the scrape target and the loaded alert rules.

Checks on 2026-12-25:
- **Collector:** the second manual run published both disks and finished with `Main: Completed`. The timer is enabled.
- **Scrutiny to Telegram:** notifications arrived for `sda` and `sdb`.
- **Prometheus:** all 9 targets `up`, including `proxmox_smart` at `192.168.1.50:9633`. All 7 rules `ok`. `smartctl_device_smart_status` is `1` for `sda` and `sdb`.
- **Firing alerts:** `DiskPendingSectors` and `DiskReportedUncorrectable` are both firing for `sda`. No disk alerts for `sdb`.
- **`sdb` SMART:** overall PASSED, Reallocated, Pending and Uncorrectable all 0, error log empty, 5,644 power-on hours, 48 °C now (51 °C max).

## Follow-Ups
- `sda`: run `smartctl -l error /dev/sda` and `journalctl -k | grep -i 'I/O error'` on the Proxmox host, then record the result here. Not yet run.
- Replace `sda`. The SSD replacement is a longer-term item. The nightly backup has already moved to `backup` storage.
- `sdb` is no longer unused. It is the `vmstore` VG (thin pool `vmstore-thin`) and holds all three lab VMs. Do not wipe or reformat it without a decision.
- Confirm which device the `sdb` Scrutiny failure belongs to: check the `sdb` device page in the hub UI, and `journalctl -u scrutiny-collector` on the Proxmox host. Do not treat the `sdb` label as a failure until this is confirmed.
- Scrutiny notifications may repeat on each 15-minute collection run while `sda` is flagged. Check the 19:35 and later runs, and tune if it is too noisy.
- Proxmox backup job writes to `backup` (CIFS on `192.168.1.240`), applied 2026-12-25. Tonight's 02:00 run is the first test. Check it in the morning.
