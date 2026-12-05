# Lab 10: Central Observability with Prometheus & Grafana

## Scenario & Objective
Production multi-node infrastructures require centralized telemetry to detect resource bottlenecks, disk exhaustion, and service failures before outages occur. In this capstone lab, I automated the fleet-wide deployment of **Prometheus Node Exporter** across all three Rocky Linux servers via **Ansible**, deployed **Prometheus** and **Grafana** as **rootless Podman Systemd Quadlets**, and verified live metric collection across compute, storage, and identity nodes.

## Observability Architecture
* **Telemetry Agents (`node_exporter`):** Deployed via Ansible (`deploy-node-exporter.yml`) across `rocky-lab01`, `rocky-nfs01`, and `rocky-idm01` on TCP/9100 with `--collector.systemd` enabled.
* **Metrics & Visualization Stack (`rocky-lab01`):** Rootless Podman Quadlets (`prometheus.container` on TCP/9091, `grafana.container` on TCP/3000) with SELinux-labeled persistent bind mounts (`:Z`).

## Implementation Summary
1. **Automated Agent Rollout:** Authored an idempotent Ansible playbook (`deploy-node-exporter.yml`) creating a non-login system user (`node_exporter`), configuring systemd units, and opening port `9100/tcp` in `firewalld` across all three nodes.
2. **Rootless Monitoring Stack:** Configured Prometheus scrape jobs in `prometheus.yml` and ran Prometheus + Grafana via native `systemd` user Quadlets surviving reboots via `loginctl enable-linger`.
3. **End-to-End Verification:** Confirmed all targets report `"health":"up"` via Prometheus's `/api/v1/targets` API and visualized per-host CPU, RAM, XFS filesystem, and systemd unit metrics in Grafana.

## Proof of Work
* **Fleet Deployment Playbook:** [`deploy-node-exporter.yml`](./deploy-node-exporter.yml)
* **Prometheus Scrape Config:** [`configs/prometheus.yml`](./configs/prometheus.yml)
* **Podman Quadlets:** [`configs/prometheus.container`](./configs/prometheus.container), [`configs/grafana.container`](./configs/grafana.container)
* **Target Health & Verification Output:** [`verification-output.txt`](./verification-output.txt)
