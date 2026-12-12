# Lab 07: Enterprise Fleet Automation with Ansible

## Scenario & Objective
Manual configuration across multiple servers introduces configuration drift and human error. In this lab, I configured `rocky-lab01` as an Ansible control node and authored an idempotent playbook (`site-baseline.yml`) to automate package baselines, NTP synchronization, operations user provisioning, SSH key deployment, validated `sudoers.d` rules, and `sshd` hardening across both `rocky-lab01` and `rocky-nfs01`.

## Architecture & Tools
* **Control Node:** `rocky-lab01.lab.local` running `ansible-core` + `ansible.posix` over Ed25519 SSH
* **Managed Fleet:** `web_compute` (`rocky-lab01`) and `storage` (`rocky-nfs01`) grouped under `enterprise_fleet`
* **Key Modules:** `ansible.builtin.dnf`, `service`, `user`, `copy` (with `visudo -cf`), `lineinfile` (with `sshd -t`), and `ansible.posix.authorized_key`
* **Raspberry Pis:** `pi5` (`192.168.1.75`) and `pi400` (`192.168.1.209`) in the `raspberry_pi` group. Rootless Podman Quadlets are managed as user services with `ansible.builtin.systemd_service` (`scope: user`). The firewall uses `community.general.ufw`.

## Implementation Summary
1. **Inventory & Config:** Created [`ansible.cfg`](./ansible.cfg) and [`inventory.ini`](./inventory.ini) organizing nodes by functional role, then transitioned `remote_user` to the newly provisioned `ansible-ops` service account for unattended `NOPASSWD` automation.
2. **Safe Configuration Validation:** Used `validate: "/usr/sbin/visudo -cf %s"` for `/etc/sudoers.d/` and `validate: "/usr/sbin/sshd -t -f %s"` before reloading `sshd` via a handler—preventing syntax errors from locking out administrators.
3. **Idempotency Verification:** Executed `site-baseline.yml` twice back-to-back, confirming `changed=0` on the second pass across all managed nodes.
4. **Raspberry Pi rebuild:** [`pi-rebuild.yml`](./pi-rebuild.yml) rebuilds both Pis from this repo. Play 1 installs Podman, chrony and rsync, enables lingering, and installs the off-site sync script and timers. Play 2 rebuilds the Pi 5 (NPM, Vaultwarden, Homepage) and Play 3 rebuilds the Pi 400 (Uptime Kuma). Each copies its Quadlets, backup script and timers, then starts the services and enables the backup timers. Play 4 hardens SSH (`PermitRootLogin no`, `PasswordAuthentication no`, `sshd -t` before reload) and sets `ufw` so only the LAN can reach SSH. Port `81` is closed to the LAN on the Pi 5, and port `3001` on the Pi 400 is open only from the Pi 5.
5. **Raspberry Pi restore:** [`pi-restore.yml`](./pi-restore.yml) runs from the control node after the rebuild, with the shared task file [`restore-volume.yml`](./restore-volume.yml). It decrypts the newest off-site `.tar.age` archive for each service (chosen by filename timestamp) with the age key on the control node and checks the tar. It defaults to a dry run, which imports into a scratch volume and checks the expected file. A live run (`-e dry_run=false`) stops the service, saves the current volume to `/home/aj/restore-safety/` on the Pi, replaces the volume, checks the expected file, and restarts the service. If the import fails, the saved copy is put back. Put the archives in `/home/aj/restore-archives`, and copy the age key to `/home/aj/.age/homelab-backup.key`. Delete the key after the run.

## Troubleshooting & Operational Notes
* **`ansible-core` Collections:** Installed `ansible.posix` via `ansible-galaxy collection install ansible.posix` since `ansible-core` ships only with `ansible.builtin` modules.
* **Pi Playbook Collections:** `pi-rebuild.yml` needs `community.general` (`ansible-galaxy collection install community.general`). Run `ansible-playbook --syntax-check` on both Pi playbooks before a real run. Both Pis have been rebuilt with `pi-rebuild.yml`, after a `--check --diff` pass (see Pi Rebuild Verification below). `pi-restore.yml` has not been run against live archives.
* **Restore Scope:** `pi-restore.yml` restores only the Vaultwarden and Uptime Kuma volumes. Configs come from `pi-rebuild.yml`, and the Pi 5 secrets still come from Vaultwarden.
* **Dry-Run (`--check`) Caveat:** Running `--check` before `ansible-ops` existed failed on `ansible.posix.authorized_key` because the preceding `user` task only simulated user creation; running live first resolved the dependency and allowed clean `--check` and idempotency passes afterward.

## Pi Rebuild Verification
* **Pi 400 (`pi400`):** `--check --diff` ran with `ok=20 changed=6 failed=0`. The real run reported `ok=24 changed=6 failed=0 skipped=1`. Afterwards root login and password SSH were off, ufw was active with SSH allowed from the LAN and port 3001 from the Pi 5, chrony was synced, Uptime Kuma was active, and the backup and off-site timers were active. `https://kuma.ajhomelab.com` loads.
* **Pi 5 (`pi5`):** `--check --diff` ran with `ok=22 changed=9 failed=0`. The real run reported `ok=26 changed=9 failed=0 skipped=2`. Afterwards lingering was enabled for `aj`, root login and password SSH were off, ufw allowed 22, 80 and 443 from the LAN only, the Vaultwarden, NPM and Homepage containers were running, and the Vaultwarden off-site timer was active. Vaultwarden, Homepage and `https://npm.ajhomelab.com` load from the LAN.
* **Check mode:** the service and timer tasks are skipped under `--check` because they depend on packages installed in the same run. The check results show what would change, not a full preview.
* **Remote SSH:** the Pi 5 accepts key logins over the WireGuard tunnel. See [Lab 22](../22-wireguard-vpn-network-segmentation/README.md).

## Proof of Work
* **Ansible Configuration:** [`ansible.cfg`](./ansible.cfg)
* **Host Inventory:** [`inventory.ini`](./inventory.ini)
* **Baseline Hardening Playbook:** [`site-baseline.yml`](./site-baseline.yml)
* **Raspberry Pi Rebuild Playbook:** [`pi-rebuild.yml`](./pi-rebuild.yml)
* **Raspberry Pi Restore Playbook:** [`pi-restore.yml`](./pi-restore.yml)
* **Fleet Verification & Idempotency Output:** [`verification-output.txt`](./verification-output.txt)
