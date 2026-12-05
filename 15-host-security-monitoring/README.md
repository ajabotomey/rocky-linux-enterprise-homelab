# Lab 15: Host Intrusion Detection & Prevention (`auditd`, `Fail2ban` & `AIDE`)

## Scenario & Objective
Defense-in-depth requires continuous host-level auditing, automated brute-force mitigation, and cryptographic file integrity verification across every server in the fleet. In this lab, I used **Ansible** to deploy **Linux Audit (`auditd`)**, **Fail2ban**, and **AIDE (Advanced Intrusion Detection Environment)** across all three Rocky Linux nodes (`rocky-lab01`, `rocky-nfs01`, and `rocky-idm01`).

## Security Monitoring Architecture
* **Kernel File & Privilege Auditing (`auditd`):** Custom watch rules ([`configs/99-enterprise-security.rules`](./configs/99-enterprise-security.rules)) tracking write/attribute changes on `/etc/passwd`, `/etc/group`, `/etc/shadow`, `/etc/sudoers`, `/etc/sudoers.d/`, and `/etc/ssh/sshd_config`.
* **Automated SSH Intrusion Prevention (`Fail2ban`):** `systemd`-backed `sshd` jail ([`configs/sshd-hardening.local`](./configs/sshd-hardening.local)) banning repeated failed login attempts (`maxretry = 5`, `bantime = 10m`) dynamically via `firewallcmd-rich-rules`.
* **Cryptographic File Integrity Monitoring (`AIDE`):** Generated `/var/lib/aide/aide.db.gz` baselines across all three VMs and scheduled automated daily checks via [`configs/aide-check.service`](./configs/aide-check.service) and [`configs/aide-check.timer`](./configs/aide-check.timer), shipping findings into Loki via Promtail.

## Implementation Summary
1. **Auditd & Fail2ban Rollout:** Authored [`deploy-security-monitoring.yml`](./deploy-security-monitoring.yml) to install EPEL, `audit`, `fail2ban`, `fail2ban-firewalld`, and `aide`, load kernel audit rules via `augenrules --load`, and start `auditd` and `fail2ban` fleet-wide.
2. **AIDE Baseline & Daily Timer:** Authored [`deploy-aide-fim.yml`](./deploy-aide-fim.yml) to initialize `/var/lib/aide/aide.db.gz` and enable `aide-check.timer` across `enterprise_fleet`.
3. **Fleet-Wide Verification:** Verified `auditd`, `fail2ban`, and `aide-check.timer` active status, `auditctl -l` kernel rule loading, `fail2ban-client status sshd` jail registration, and baseline database presence across all three nodes.

## Proof of Work
* **Ansible Playbooks:** [`deploy-security-monitoring.yml`](./deploy-security-monitoring.yml), [`deploy-aide-fim.yml`](./deploy-aide-fim.yml)
* **Security Configs & Units:** [`configs/99-enterprise-security.rules`](./configs/99-enterprise-security.rules), [`configs/sshd-hardening.local`](./configs/sshd-hardening.local), [`configs/aide-check.service`](./configs/aide-check.service), [`configs/aide-check.timer`](./configs/aide-check.timer)
* **Fleet Verification Output:** [`verification-output.txt`](./verification-output.txt)
