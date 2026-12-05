# Lab 13: Centralized Log Aggregation with Grafana Loki & Promtail

## Scenario & Objective
Troubleshooting multi-node environments by SSHing into individual servers to inspect `journalctl` does not scale during outages or security audits. In this lab, I deployed **Grafana Loki** as a rootless Podman Systemd Quadlet on `rocky-lab01` and automated the fleet-wide rollout of **Promtail** across all three Rocky Linux servers (`rocky-lab01`, `rocky-nfs01`, and `rocky-idm01`) via **Ansible** to centralize `systemd` journal logs.

## Logging Architecture
* **Log Aggregation Engine (`rocky-lab01`):** Rootless Podman Quadlet (`loki.container`) running `grafana/loki:latest` with local TSDB storage (`schema v13`), host UID `10001` volume mapping (`podman unshare chown`), SELinux `:Z` volume labels, and HTTP ingestion open on `3100/tcp`.
* **Log Shippers (`promtail`):** Deployed via Ansible (`deploy-promtail.yml`) across all three nodes (`rocky-lab01`, `rocky-nfs01`, `rocky-idm01`), tailing `systemd-journal` with relabeled `host`, `unit`, and `level` metadata and pushing to `http://lab.local`.

## Implementation Summary
1. **Rootless Loki Deployment:** Authored [`configs/loki-config.yml`](./configs/loki-config.yml) and [`configs/loki.container`](./configs/loki.container), configured subordinate UID `10001` ownership on `~/observability/loki/data`, opened `3100/tcp` in `firewalld`, and verified `/ready` status.
2. **Fleet-Wide Promtail Rollout:** Authored an idempotent Ansible playbook ([`deploy-promtail.yml`](./deploy-promtail.yml)) installing Promtail `3.3.2` and configuring `promtail.service` across `enterprise_fleet`.
3. **End-to-End Ingestion Verification:** Verified `promtail.service` active status on all three nodes via Ansible and confirmed all three FQDNs (`rocky-idm01.lab.local`, `rocky-lab01.lab.local`, `rocky-nfs01.lab.local`) appeared in Loki's `/loki/api/v1/label/host/values` endpoint.

## Proof of Work
* **Ansible Deployment Playbook:** [`deploy-promtail.yml`](./deploy-promtail.yml)
* **Loki & Promtail Configs:** [`configs/loki-config.yml`](./configs/loki-config.yml), [`configs/loki.container`](./configs/loki.container), [`configs/promtail-config.yml`](./configs/promtail-config.yml)
* **Service & Ingestion Verification:** [`verification-output.txt`](./verification-output.txt)
