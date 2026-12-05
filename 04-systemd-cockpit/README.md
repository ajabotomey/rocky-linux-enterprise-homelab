# Lab 04: Custom Systemd Services, Timers & Cockpit Web Console

## Scenario & Objective
Modern Enterprise Linux environments favor `systemd` timers over legacy `cron` jobs for native `journald` logging, dependency ordering, and security isolation. In this lab, I authored a system health-monitoring script, packaged it as a hardened `systemd` `oneshot` service triggered by a persistent `.timer` unit, and enabled the Cockpit web management console.

## Architecture & Tools
* **Automation & Scheduling:** Custom Bash script (`/usr/local/sbin/syshealth-check.sh`), `systemd` `.service` & `.timer` units
* **Logging & Observability:** `systemd-journald` (`journalctl`), `logger`
* **Web Administration:** Cockpit (`cockpit.socket` on TCP/9090) secured via `firewalld`

## Implementation Summary
1. **Monitoring Script:** Built `syshealth-check.sh` to audit `/mnt/appdata` XFS utilization and `httpd` service state, writing structured output to both `/var/log/syshealth-check.log` and `journald`.
2. **Systemd Units:** Created `syshealth-check.service` (`Type=oneshot` with `ProtectHome=yes` and `NoNewPrivileges=yes`) and `syshealth-check.timer` (`Persistent=true`, 5-minute interval).
3. **Cockpit Enablement:** Installed `cockpit` from the local repository, activated `cockpit.socket` for zero-idle-memory socket activation, and opened the `cockpit` service in `firewalld`.

## Proof of Work
* **Health Check Script:** [`configs/syshealth-check.sh`](./configs/syshealth-check.sh)
* **Systemd Service Unit:** [`configs/syshealth-check.service`](./configs/syshealth-check.service)
* **Systemd Timer Unit:** [`configs/syshealth-check.timer`](./configs/syshealth-check.timer)
* **Verification Output:** [`verification-output.txt`](./verification-output.txt)
