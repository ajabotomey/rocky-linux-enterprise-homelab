# Lab 07: Enterprise Fleet Automation with Ansible

## Scenario & Objective
Manual configuration across multiple servers introduces configuration drift and human error. In this lab, I configured `rocky-lab01` as an Ansible control node and authored an idempotent playbook (`site-baseline.yml`) to automate package baselines, NTP synchronization, operations user provisioning, SSH key deployment, validated `sudoers.d` rules, and `sshd` hardening across both `rocky-lab01` and `rocky-nfs01`.

## Architecture & Tools
* **Control Node:** `rocky-lab01.lab.local` running `ansible-core` + `ansible.posix` over Ed25519 SSH
* **Managed Fleet:** `web_compute` (`rocky-lab01`) and `storage` (`rocky-nfs01`) grouped under `enterprise_fleet`
* **Key Modules:** `ansible.builtin.dnf`, `service`, `user`, `copy` (with `visudo -cf`), `lineinfile` (with `sshd -t`), and `ansible.posix.authorized_key`

## Implementation Summary
1. **Inventory & Config:** Created [`ansible.cfg`](./ansible.cfg) and [`inventory.ini`](./inventory.ini) organizing nodes by functional role, then transitioned `remote_user` to the newly provisioned `ansible-ops` service account for unattended `NOPASSWD` automation.
2. **Safe Configuration Validation:** Used `validate: "/usr/sbin/visudo -cf %s"` for `/etc/sudoers.d/` and `validate: "/usr/sbin/sshd -t -f %s"` before reloading `sshd` via a handler—preventing syntax errors from locking out administrators.
3. **Idempotency Verification:** Executed `site-baseline.yml` twice back-to-back, confirming `changed=0` on the second pass across all managed nodes.

## Troubleshooting & Operational Notes
* **`ansible-core` Collections:** Installed `ansible.posix` via `ansible-galaxy collection install ansible.posix` since `ansible-core` ships only with `ansible.builtin` modules.
* **Dry-Run (`--check`) Caveat:** Running `--check` before `ansible-ops` existed failed on `ansible.posix.authorized_key` because the preceding `user` task only simulated user creation; running live first resolved the dependency and allowed clean `--check` and idempotency passes afterward.

## Proof of Work
* **Ansible Configuration:** [`ansible.cfg`](./ansible.cfg)
* **Host Inventory:** [`inventory.ini`](./inventory.ini)
* **Baseline Hardening Playbook:** [`site-baseline.yml`](./site-baseline.yml)
* **Fleet Verification & Idempotency Output:** [`verification-output.txt`](./verification-output.txt)
