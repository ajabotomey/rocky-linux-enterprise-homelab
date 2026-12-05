# Lab 16: Container Orchestration with Lightweight Kubernetes (`k3s`)

## Scenario & Objective
While rootless Podman Quadlets excel at running single-host services, multi-replica scaling, automated health probes, and self-healing workloads require container orchestration. In this lab, I deployed **k3s** on `rocky-lab01` alongside existing host services (`httpd`, Cockpit, Prometheus, Grafana, Loki, and Alertmanager) without port conflicts, and deployed a declarative multi-replica web application exposed via a `NodePort` service.

## Cluster & Networking Architecture
* **Kubernetes Distribution:** Lightweight Kubernetes (`k3s v1.37.3+k3s1`) with `containerd` runtime and `k3s-selinux` enforcing policy on Rocky Linux.
* **Port & Firewall Coexistence:** Installed with `--disable traefik` so port `80` remains dedicated to Apache `httpd`; opened `6443/tcp` (Kubernetes API), `10250/tcp` (kubelet), and `30080/tcp` (`NodePort`) in `firewalld`, and added Pod (`10.42.0.0/16`) and Service (`10.43.0.0/16`) CIDRs to the `trusted` zone.
* **Workload Design ([`manifests/web-app-stack.yaml`](./manifests/web-app-stack.yaml)):**
  * Dedicated `enterprise-app` Namespace
  * 2-replica `web-frontend` Deployment (`nginx:alpine`) with CPU/memory requests & limits and HTTP liveness/readiness probes
  * `web-frontend-svc` `NodePort` Service exposing the deployment on `30080/tcp`

## Implementation & Troubleshooting Summary
1. **Cluster Installation & Tuning:** Installed `k3s` with `--write-kubeconfig-mode 644`, configured `firewalld` trusted zones for cluster CIDRs, and expanded `rocky-lab01` memory to 4 GiB in Proxmox VE to eliminate embedded SQLite (`kine`) disk I/O contention.
2. **Declarative Deployment & Self-Healing:** Applied [`manifests/web-app-stack.yaml`](./manifests/web-app-stack.yaml), verified both `nginx:alpine` replicas passed readiness probes (`1/1 Ready`), tested pod deletion self-healing, and confirmed `HTTP/1.1 200 OK` on `localhost:30080`.

## Proof of Work
* **Kubernetes Manifest:** [`manifests/web-app-stack.yaml`](./manifests/web-app-stack.yaml)
* **Cluster, Workload & Firewall Verification:** [`verification-output.txt`](./verification-output.txt)
