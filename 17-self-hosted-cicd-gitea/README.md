# Lab 17: Self-Hosted Git & CI/CD Pipeline with Gitea Actions

## Scenario & Objective
Manually running syntax checks and dry-runs before deploying infrastructure code is error-prone and inconsistent. In this lab, I deployed a self-hosted **Gitea** Git server as a rootless Podman Systemd Quadlet on `rocky-lab01`, registered a local **Gitea Actions Runner (`act_runner`)** backed by the rootless Podman socket, and built an automated CI pipeline that validates **Ansible playbooks**, **OpenTofu HCL**, and **Kubernetes YAML manifests** on every push to `main`.

## CI/CD Architecture
* **Git Server (`gitea.container`):** Rootless Podman Quadlet (`gitea/gitea:latest-rootless`) exposing HTTP on `3030/tcp` and SSH on `2222/tcp` with Gitea Actions enabled (`GITEA__actions__ENABLED=true`) and SELinux `:Z` volume mounts.
* **CI Runner (`act_runner.service`):** User `systemd` service registered with the `rocky-host:host` label and bound to rootless `podman.socket` (`/run/user/1000/podman/podman.sock`).
* **Automated Validation Workflow ([`.gitea/workflows/infra-validation.yml`](./.gitea/workflows/infra-validation.yml)):**
  1. Checks out the repository from the local Gitea server (`http://localhost:3030/aj/enterprise-homelab-ci.git`).
  2. Runs `ansible-playbook --syntax-check` across fleet playbooks (`deploy-promtail.yml`, `deploy-security-monitoring.yml`, `deploy-aide-fim.yml`).
  3. Runs `tofu fmt -check -recursive`, `tofu init -backend=false`, and `tofu validate` on Lab 12's OpenTofu configuration.
  4. Runs `kubectl apply --dry-run=client` on Lab 16's Kubernetes manifests.

## Proof of Work
* **CI Workflow Definition:** [`.gitea/workflows/infra-validation.yml`](./.gitea/workflows/infra-validation.yml)
* **Quadlet & Runner Service Units:** [`configs/gitea.container`](./configs/gitea.container), [`configs/act_runner.service`](./configs/act_runner.service)
* **Service, Health & Firewall Verification:** [`verification-output.txt`](./verification-output.txt)
