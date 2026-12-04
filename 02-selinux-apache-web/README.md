# Lab 02: SELinux Enforcement, Firewalld & Custom Apache Hosting

## Scenario & Objective
In enterprise environments, security policies require SELinux to remain in `Enforcing` mode while hosting web applications from non-standard directories (`/srv/webapp`). In this lab, I deployed `httpd`, diagnosed an SELinux `403 Forbidden` denial, applied persistent SELinux file contexts, and configured `firewalld`.

## Architecture & Tools
* **Web Server:** Apache (`httpd`) installed from local DVD repo
* **Mandatory Access Control:** SELinux (`Enforcing` mode), `semanage fcontext`, `restorecon`, `ausearch`
* **Host Firewall:** `firewalld` (`public` zone)

## Troubleshooting & Resolution
* **Symptom:** `curl http://localhost` returned `403 Forbidden` despite valid POSIX permissions (`0755`/`0644`).
* **Root Cause:** `ausearch -m AVC` revealed `httpd` was denied `read` access because `/srv/webapp` carried the default `var_t` context instead of `httpd_sys_content_t`.
* **Fix:** Registered a persistent SELinux policy rule (`semanage fcontext -a -t httpd_sys_content_t "/srv/webapp(/.*)?"`) and relabeled the directory using `restorecon -Rv /srv/webapp`.

## Proof of Work
* **Apache VirtualHost Config:** [`configs/webapp.conf`](./configs/webapp.conf)
* **Verification & Audit Output:** [`verification-output.txt`](./verification-output.txt)
