# Lab 05: Rootless Containers with Podman & Systemd Quadlets

## Scenario & Objective
Enterprise Linux security standards favor rootless containers to eliminate daemon single points of failure and minimize privilege-escalation blast radius. In this lab, I configured user lingering, deployed an unprivileged Nginx container declaratively using a Podman Systemd Quadlet, applied SELinux volume relabeling (`:Z`), and exposed the service through `firewalld`.

## Architecture & Tools
* **Container Runtime:** Rootless Podman (daemonless, non-root execution)
* **Service Lifecycle:** Podman Systemd Quadlet (`web-portal.container`) + `loginctl enable-linger`
* **Security & Networking:** SELinux private volume relabeling (`:Z` / `container_file_t`), `firewalld` (`8080/tcp`)

## Implementation Summary
1. **Lingering & Isolation:** Enabled `loginctl enable-linger` so user-level `systemd` services start automatically at boot without requiring an active login session.
2. **Declarative Quadlet:** Authored `web-portal.container` under `~/.config/containers/systemd/` with `Restart=always` and read-only SELinux-labeled bind mounts (`:ro,Z`).
3. **Network Exposure:** Mapped unprivileged host port `8080` to container port `80` and permitted `8080/tcp` in `firewalld`.

## Proof of Work
* **Podman Quadlet File:** [`configs/web-portal.container`](./configs/web-portal.container)
* **Verification Output:** [`verification-output.txt`](./verification-output.txt)
