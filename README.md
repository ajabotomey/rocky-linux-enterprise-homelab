# Enterprise Linux & Proxmox Homelab

A hands-on multi-node infrastructure lab built on **Proxmox VE** using **Rocky Linux**, designed to simulate real-world Enterprise Linux administration, identity management, internal PKI, secrets management, network segmentation & VPN, security hardening, storage architecture, database administration, automation, observability, centralized logging, incident alerting, host intrusion detection, disaster recovery, immutable golden images, Infrastructure as Code, container orchestration, self-hosted CI/CD, off-host monitoring, a self-hosted password manager behind a TLS reverse proxy, managed-switch VLANs, an iPad wall monitor, and SMART disk health monitoring.

## Network Topology

The lab has three parts: the Rocky Linux nodes on Proxmox, two Raspberry Pis on the home LAN, and the admin PC reaching both over WireGuard. Everything shares the home subnet `192.168.1.0/24`.

```mermaid
flowchart TB
    ADMIN["Admin PC<br/>WireGuard client (10.200.0.x)"]
    TG["Telegram Bot API<br/>(Kuma alerts)"]
    CF["Cloudflare DNS<br/>ajhomelab.com (DNS only)"]
    LE["Let's Encrypt<br/>wildcard cert via DNS-01"]

    subgraph LAN["Home LAN 192.168.1.0/24 (router 192.168.1.1)"]
        direction TB

        subgraph Proxmox["Proxmox VE Hypervisor · 192.168.1.50 (q35 / OVMF UEFI / VirtIO)"]
            direction TB

            subgraph IDM["rocky-idm01.lab.local · 192.168.1.219 (Identity, DNS & PKI CA)"]
                IPA["FreeIPA Domain Controller<br/>LDAP · Kerberos KDC · BIND DNS · Dogtag PKI<br/>Realm: LAB.LOCAL"]
                AGT3["Node Exporter (:9100) · Promtail<br/>auditd · Fail2ban · AIDE FIM"]
            end

            subgraph NFS["rocky-nfs01.lab.local · 192.168.1.41 (Storage Server)"]
                NFSSRV["Kerberized NFSv4 Server<br/>/srv/nfs/shared (sec=krb5p)<br/>PostgreSQL Off-Host Backups"]
                AGT2["Node Exporter (:9100) · Promtail<br/>auditd · Fail2ban · AIDE FIM"]
            end

            subgraph LAB["rocky-lab01.lab.local · 192.168.1.166 (Compute, Gateway, Database, Secrets & Observability)"]
                VPN["WireGuard VPN Gateway (:51820/udp)<br/>wg0 (10.200.0.1/24) · firewalld Trusted Zone & NAT"]
                APP["Apache HTTPD (:80) · SELinux Enforcing<br/>LVM/XFS Pool (/mnt/appdata)<br/>Cockpit (:9090) & Systemd Timers"]
                DB["PostgreSQL (:5432 · SCRAM-SHA-256)<br/>enterprise_db · Automated pg_dump Timer"]
                PROXY["Nginx TLS Reverse Proxy (:8443)<br/>FreeIPA-Signed X.509 Certs (certmonger)<br/>grafana.lab.local · git.lab.local"]
                POD["Rootless Podman Quadlets<br/>Nginx (:8080) · Prometheus (:9091) · Alertmanager (:9093)<br/>Grafana (:3000) · Loki (:3100) · Gitea (:3030/:2222) · OpenBao (:8200)"]
                K3S["k3s Kubernetes (:6443)<br/>enterprise-app Deployment (NodePort :30080)"]
                ANS["Ansible Control Node · Gitea Actions Runner<br/>Packer Image Builder · OpenTofu IaC Engine"]
                AGT1["Node Exporter (:9100) · Promtail<br/>auditd · Fail2ban · AIDE FIM"]
            end

            TPL["Golden VM Templates<br/>9000 (Manual) · 9101 (Packer + Kickstart Automated)"]
            DR["Proxmox Backup & DR (vzdump / ZSTD)<br/>QEMU Guest Agent Quiescing · Snapshot & Restore Drills"]
        end

        subgraph PIS["Raspberry Pis (outside Proxmox)"]
            direction TB
            PI5["Raspberry Pi 5 · 192.168.1.75 (Debian 13)<br/>Nginx Proxy Manager (:80/:443 · admin at npm.ajhomelab.com)<br/>Vaultwarden 1.37.5 · vaultwarden.ajhomelab.com<br/>Nightly backup (03:30 GMT) · ufw LAN-only"]
            PI4["Raspberry Pi 400 · ajhomelab-node2 · 192.168.1.209 (wired primary, Wi-Fi backup 192.168.1.210)<br/>Uptime Kuma 2.x at kuma.ajhomelab.com (:3001 from Pi 5 only)<br/>Off-host monitors · Telegram alerts · nightly backup (03:00)<br/>Wall monitor page (:8080, Lab 26)"]
        end
    end

    %% Remote access over WireGuard
    ADMIN -->|"WireGuard (:51820/udp) · routes 192.168.1.0/24"| VPN
    ADMIN -->|"HTTPS vaultwarden.ajhomelab.com"| PI5
    VPN -->|"Split-tunnel routing & masquerade"| LAB

    %% Identity, PKI & Kerberos
    LAB <-->|"SSSD · Kerberos SSO · DNS · ipa-getcert"| IPA
    NFS <-->|"SSSD · Kerberos SSO · DNS"| IPA
    PROXY -->|"HTTPS termination (:8443)"| POD

    %% Storage & backups
    APP <-->|"Encrypted NFSv4 mount (sec=krb5p)"| NFSSRV
    DB -->|"Daily pg_dump.gz (sec=krb5p)"| NFSSRV

    %% Automation
    ANS -.->|"SSH / idempotent playbooks"| NFS
    ANS -.->|"SSH / idempotent playbooks"| IDM
    ANS -.->|"Packer build (Kickstart :8802)"| TPL
    ANS -.->|"OpenTofu clone & lifecycle"| Proxmox
    ANS -.->|"KV v2 secrets API (:8200)"| POD

    %% Observability & logging
    POD -->|"Scrape metrics (:9100)"| AGT1
    POD -->|"Scrape metrics (:9100)"| AGT2
    POD -->|"Scrape metrics (:9100)"| AGT3
    AGT1 -.->|"Push journal & security logs (:3100)"| POD
    AGT2 -.->|"Push journal & security logs (:3100)"| POD
    AGT3 -.->|"Push journal & security logs (:3100)"| POD

    %% Off-host monitoring (Lab 23) and public TLS (Lab 24)
    PI4 -->|"HTTP(S) / SSH / NFS checks"| LAB
    PI4 -->|"HTTP(S) / SSH checks"| NFS
    PI4 -->|"HTTP(S) / SSH checks"| IDM
    PI4 -->|"HTTPS check"| PI5
    PI4 -->|"Alerts"| TG
    PI4 -->|"Wall monitor queries (:9091, :9093)"| POD
    IPAD["iPad wall display"] -->|"HTTP :8080"| PI4
    PI5 -.->|"DNS-01 TXT challenge"| CF
    LE -.->|"Certificate issuance"| PI5
```

### Addressing

| Segment | Range | Notes |
| :--- | :--- | :--- |
| Home LAN | `192.168.1.0/24` | Router at `192.168.1.1`. Hosts: Proxmox host `.50`, `rocky-lab01` `.166`, `rocky-nfs01` `.41`, `rocky-idm01` `.219`, Raspberry Pi 5 `.75`, Raspberry Pi 400 `.209` (Wi-Fi, static; wired primary) |
| WireGuard tunnel | `10.200.0.0/24` | Gateway `10.200.0.1` on `rocky-lab01` (Lab 22). Clients route `10.200.0.0/24` and `192.168.1.0/24` |
| Internal DNS | `lab.local` | FreeIPA BIND on `rocky-idm01` (`grafana.lab.local`, `git.lab.local`) |
| Public DNS | `ajhomelab.com` | Cloudflare, DNS only, A records to LAN addresses. Wildcard certificate for `*.ajhomelab.com` (Lab 24) |

Remote access uses only the WireGuard port (`51820/udp`). No service is port-forwarded from the internet. Vaultwarden is reachable from home or the VPN only.

## Lab Nodes
* **Hypervisor:** Proxmox VE at `192.168.1.50` (`q35` chipset, OVMF UEFI, VirtIO paravirtualized drivers, `vzdump` ZSTD backups)
* **Rocky Linux nodes:**
  * `rocky-lab01.lab.local` (`192.168.1.166`) — Compute/Application Server, WireGuard VPN Gateway, PostgreSQL Database Host, OpenBao Secrets Vault, TLS Reverse Proxy, Ansible Control Node, Packer & OpenTofu Workstation, Gitea CI/CD Hub, Observability Stack & k3s Node
  * `rocky-nfs01.lab.local` (`192.168.1.41`) — Centralized Kerberized NFSv4 Storage & Backup Server
  * `rocky-idm01.lab.local` (`192.168.1.219`) — FreeIPA (IdM) Domain Controller (LDAP + Kerberos + DNS + Dogtag PKI CA)
* **Raspberry Pi 5** (`192.168.1.75`, Debian 13) — Nginx Proxy Manager as the TLS front door for home services, with its admin UI at `https://npm.ajhomelab.com`, and the Vaultwarden password manager (Lab 24)
* **Raspberry Pi 400** (`ajhomelab-node2`, `192.168.1.209` wired primary, `192.168.1.210` Wi-Fi backup, static addresses set on the Pi, see Lab 23) — Off-host Uptime Kuma monitor at `https://kuma.ajhomelab.com` with Telegram alerts, so it keeps watching when the lab is down (Lab 23). It also serves the iPad wall monitor on `:8080` (Lab 26)
* **Raspberry Pi rebuild and restore** — Ansible playbooks in `07-ansible-automation/` rebuild both Pis from this repo and restore their data from the encrypted off-site backups (Lab 07)
* **Core Focus:** RHCSA/RHCE-aligned systems administration, SELinux enforcement, LVM & Kerberized NFSv4 storage, PostgreSQL administration & DR, OpenBao secrets management, WireGuard VPN & `firewalld` segmentation, systemd, rootless Podman, k3s container orchestration, Ansible automation, FreeIPA centralized identity & PKI, Nginx TLS reverse proxy, Nginx Proxy Manager with Let's Encrypt DNS-01, Vaultwarden, Prometheus/Grafana observability, Alertmanager incident response, Uptime Kuma off-host monitoring, Loki centralized logging, host security monitoring (`auditd`/`Fail2ban`/`AIDE`), Proxmox backup/DR, Packer golden images, OpenTofu Infrastructure as Code, and Gitea Actions CI/CD.

## Completed Labs & Skills Matrix

| # | Lab Module | Key Technologies & Commands | Status |
| :--- | :--- | :--- | :--- |
| 00 | Proxmox Golden Template | `qemu-guest-agent`, `machine-id` reset, Proxmox Linked Clones | Completed |
| 01 | [Offline Local DNF Repository](./01-local-dnf-repository/) | `dnf`, `/etc/fstab`, ISO9660 mounts, GPG verification | Completed |
| 02 | [SELinux & Apache Web Hosting](./02-selinux-apache-web/) | `httpd`, `firewalld`, `semanage fcontext`, `restorecon`, `ausearch` | Completed |
| 03 | [LVM Storage & Live Expansion](./03-lvm-xfs-storage/) | `pvcreate`, `vgcreate`, `lvcreate`, `lvextend -r`, XFS | Completed |
| 04 | [Custom Systemd Units & Cockpit](./04-systemd-cockpit/) | `systemctl`, `journalctl`, `.service` & `.timer` units, Cockpit | Completed |
| 05 | [Rootless Containers (Podman)](./05-rootless-podman-quadlets/) | `podman`, `loginctl enable-linger`, container systemd quadlets | Completed |
| 06 | [Multi-Node NFSv4 Storage](./06-multinode-nfs-storage/) | `nfs-server`, `/etc/exports`, `exportfs`, `nfs4`, `_netdev` | Completed |
| 07 | [Ansible Fleet Automation](./07-ansible-automation/) | `ansible-core`, `ansible-playbook`, inventories, idempotent hardening | Completed |
| 08 | [Centralized Identity (FreeIPA)](./08-freeipa-centralized-identity/) | `ipa-server-install`, `sssd`, Kerberos (`kinit`), LDAP, HBAC/Sudo | Completed |
| 09 | [Kerberized NFSv4 (`sec=krb5p`)](./09-kerberized-nfs4v-storage/) | `ipa-getkeytab`, `krb5.keytab`, `sec=krb5p`, encrypted NFSv4 | Completed |
| 10 | [Central Observability](./10-central-observability-prometheus-grafana/) | `prometheus`, `grafana`, `node_exporter`, Ansible, Podman Quadlets | Completed |
| 11 | [Backup & Disaster Recovery](./11-proxmox-backup-disaster-recovery/) | Proxmox `vzdump`, `zstd`, `qemu-guest-agent`, snapshot/restore drills | Completed |
| 12 | [Infrastructure as Code](./12-infrastructure-as-code/) | OpenTofu (`tofu`), `bpg/proxmox`, HCL, API token auth, VM lifecycle | Completed |
| 13 | [Centralized Log Aggregation](./13-centralized-logging-loki/) | Grafana `loki`, `promtail`, `systemd-journal`, Ansible, Podman Quadlets | Completed |
| 14 | [Automated Incident Alerting](./14-incident-alerting-alertmanager/) | Prometheus `alertmanager`, `alert-rules.yml`, outage drill, Podman Quadlets | Completed |
| 15 | [Host Security Monitoring](./15-host-security-monitoring/) | `auditd`, `fail2ban`, `aide`, Ansible, `systemd` timers | Completed |
| 16 | [Kubernetes Basics (`k3s`)](./16-kubernetes-basics-k3s/) | `k3s`, `kubectl`, `Deployment`, `NodePort`, `k3s-selinux`, `firewalld` | Completed |
| 17 | [Self-Hosted CI/CD (`Gitea Actions`)](./17-self-hosted-cicd-gitea/) | `gitea`, `act_runner`, `podman.socket`, CI syntax/dry-run pipelines | Completed |
| 18 | [Internal PKI & Reverse Proxy](./18-reverse-proxy-tls/) | FreeIPA CA (`ipa-getcert`), `certmonger`, Nginx TLS (`:8443`), DNS | Completed |
| 19 | [Automated Golden Images (`Packer`)](./19-automated-golden-images-packer/) | `packer`, `proxmox-iso`, Kickstart (`ks.cfg`), `cloud-init`, sysprep | Completed |
| 20 | [PostgreSQL & NFS Backups](./20-postgresql-database-nfs-backups/) | `postgresql`, `scram-sha-256`, `pg_dump`, `pg_restore`, `systemd` timer | Completed |
| 21 | [Secrets Management (`OpenBao`)](./21-secrets-management-openbao/) | `openbao`, Raft storage, KV v2, HCL policies, scoped API tokens | Completed |
| 22 | [WireGuard VPN & Segmentation](./22-wireguard-vpn-network-segmentation/) | `wireguard`, `wg-quick`, `firewalld` zones/masquerade, `sysctl` | Completed |
| 23 | [Off-Host Monitoring (`Uptime Kuma`)](./23-off-host-monitoring-raspberry-pi/) | `uptime-kuma`, rootless Podman Quadlet, Telegram alerts, key-only `sshd` | Completed |
| 24 | [Password Manager behind NPM (`Vaultwarden`)](./24-vaultwarden-npm-raspberry-pi5/) | `vaultwarden`, `nginx-proxy-manager`, Cloudflare DNS-01 wildcard cert, rootless Podman, nightly backups | Completed |
| 25 | [Managed Switch & VLANs](./25-tp-link-managed-switch-vlans/) | TP-Link TL-SG108E, 802.1Q VLANs, OPNsense router-on-a-stick | In progress |
| 26 | [iPad Wall Monitor](./26-ipad-wall-monitor/) | `nginx` Podman Quadlet, Prometheus, Alertmanager, Uptime Kuma metrics, Ansible, Gitea Actions deploy | Completed |
| 27 | [Disk Health Monitoring (`SMART`)](./27-disk-health-scrutiny/) | `smartctl_exporter`, Prometheus alert rules, Scrutiny (planned) | In progress |

## Repository Conventions
* **`configs/`, Manifests, Workflows, Playbooks & IaC:** Sanitized production configuration files, systemd units, Quadlets, Gitea Actions workflows, Kubernetes YAML manifests, Ansible playbooks, Packer templates, and OpenTofu HCL files directly from lab servers.
* **`verification-output.txt` & Logs:** Captured command and plan/apply outputs proving service health, persistence, idempotency, recovery validation, and security compliance.
* **Secrets:** API tokens, Telegram bot tokens, and certificate-provider credentials are never committed. Labs record only that they exist and where they are stored on the host.
