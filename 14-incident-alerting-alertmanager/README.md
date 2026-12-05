# Lab 14: Automated Incident Alerting with Prometheus Alertmanager

## Scenario & Objective
Metrics dashboards alone require an operator to actively watch a screen to catch failures. In this lab, I deployed **Prometheus Alertmanager** as a rootless Podman Systemd Quadlet on `rocky-lab01`, authored Prometheus alerting rules covering node availability, failed `systemd` units, and filesystem saturation across all three Rocky Linux servers, and verified end-to-end alert firing and auto-resolution via a controlled outage drill.

## Alerting Architecture
* **Alertmanager Engine (`rocky-lab01`):** Rootless Podman Quadlet (`alertmanager.container`) running `prom/alertmanager:latest` on port `9093/tcp` with subordinate UID `65534` volume permissions (`podman unshare chown`) and SELinux `:Z` labels.
* **Alert Rules (`alert-rules.yml`):** Evaluated every 15 seconds by Prometheus (`:9091`) across `rocky-lab01`, `rocky-nfs01`, and `rocky-idm01`:
  * `InstanceDown` (`up == 0` for `30s`, `severity: critical`)
  * `SystemdUnitFailed` (`node_systemd_unit_state{state="failed"} == 1` for `30s`, `severity: warning`)
  * `HighDiskUsage` (`> 85%` on `xfs|ext4` mounts for `1m`, `severity: warning`)

## Implementation & Outage Drill Summary
1. **Rootless Alertmanager Setup:** Created [`configs/alertmanager.yml`](./configs/alertmanager.yml) and [`configs/alertmanager.container`](./configs/alertmanager.container), opened `9093/tcp` in `firewalld`, and verified `/-/ready` returned `OK`.
2. **Prometheus Rule Integration:** Added [`configs/alert-rules.yml`](./configs/alert-rules.yml) and wired `localhost:9093` into [`configs/prometheus.yml`](./configs/prometheus.yml).
3. **Controlled Outage & Recovery Drill:** Stopped `node_exporter` on `rocky-nfs01.lab.local` via Ansible, verified `InstanceDown` transitioned to `firing` in Prometheus (`/api/v1/alerts`) and `active` in Alertmanager (`/api/v2/alerts`), then restarted `node_exporter` and confirmed automatic recovery across all targets.

## Proof of Work
* **Alertmanager & Rule Configs:** [`configs/alertmanager.yml`](./configs/alertmanager.yml), [`configs/alertmanager.container`](./configs/alertmanager.container), [`configs/alert-rules.yml`](./configs/alert-rules.yml), [`configs/prometheus.yml`](./configs/prometheus.yml)
* **Service, Rules & Post-Recovery Verification:** [`verification-output.txt`](./verification-output.txt)
