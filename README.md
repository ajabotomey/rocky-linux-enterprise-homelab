# Enterprise Linux & Proxmox Homelab

A hands-on multi-node infrastructure lab built on **Proxmox VE** using **Rocky Linux**, designed to simulate real-world Enterprise Linux administration, identity management, internal PKI, secrets management, network segmentation & VPN, security hardening, storage architecture, database administration, automation, observability, centralized logging, incident alerting, host intrusion detection, disaster recovery, immutable golden images, Infrastructure as Code, container orchestration, and self-hosted CI/CD.

## Infrastructure Topology

```mermaid
flowchart TB
    subgraph Proxmox["Proxmox VE Hypervisor (q35 / OVMF UEFI / VirtIO)"]
        direction TB

        subgraph IDM["rocky-idm01.lab.local (Identity, DNS & PKI CA)"]
            IPA["FreeIPA Domain Controller<br/>LDAP · Kerberos KDC · BIND DNS · Dogtag PKI<br/>Realm: LAB.LOCAL"]
            AGT3["Node Exporter (:9100) · Promtail<br/>auditd · Fail2ban · AIDE FIM"]
        end

        subgraph NFS["rocky-nfs01.lab.local (Storage Server)"]
            NFSSRV["Kerberized NFSv4 Server<br/>/srv/nfs/shared (sec=krb5p)<br/>PostgreSQL Off-Host Backups"]
            AGT2["Node Exporter (:9100) · Promtail<br/>auditd · Fail2ban · AIDE FIM"]
        end

        subgraph LAB["rocky-lab01.lab.local (Compute, Gateway, Database, Secrets & Observability)"]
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

    %% Remote VPN, Identity, PKI & Kerberos Links
    VPN -->|"Split-Tunnel Routing & Masquerade"| LAB
    LAB <-->|"SSSD · Kerberos SSO · DNS · ipa-getcert"| IPA
    NFS <-->|"SSSD · Kerberos SSO · DNS"| IPA
    PROXY -->|"HTTPS Termination (:8443)"| POD

    %% Encrypted Storage & DB Backup Links
    APP <-->|"Encrypted NFSv4 Mount<br/>(sec=krb5p / krb5.keytab)"| NFSSRV
    DB -->|"Daily pg_dump.gz (sec=krb5p)"| NFSSRV

    %% Automation, Image Pipeline & IaC Links
    ANS -.->|"SSH / Idempotent Playbooks"| NFS
    ANS -.->|"SSH / Idempotent Playbooks"| IDM
    ANS -.->|"Packer Build (Kickstart :8802)"| TPL
    ANS -.->|"OpenTofu Clone & Lifecycle"| Proxmox
    ANS -.->|"KV v2 Secrets API (:8200)"| POD

    %% Observability & Logging Links
    POD -->|"Scrape Metrics (:9100)"| AGT1
    POD -->|"Scrape Metrics (:9100)"| AGT2
    POD -->|"Scrape Metrics (:9100)"| AGT3
    AGT1 -.->|"Push Journal & Security Logs (:3100)"| POD
    AGT2 -.->|"Push Journal & Security Logs (:3100)"| POD
    AGT3 -.->|"Push Journal & Security Logs (:3100)"| POD
```

## Lab Nodes
* **Hypervisor:** Proxmox VE (`q35` chipset, OVMF UEFI, VirtIO paravirtualized drivers, `vzdump` ZSTD backups)
* **Nodes:**
  * `rocky-lab01.lab.local` — Compute/Application Server, WireGuard VPN Gateway, PostgreSQL Database Host, OpenBao Secrets Vault, TLS Reverse Proxy, Ansible Control Node, Packer & OpenTofu Workstation, Gitea CI/CD Hub, Observability Stack & k3s Node
  * `rocky-nfs01.lab.local` — Centralized Kerberized NFSv4 Storage & Backup Server
  * `rocky-idm01.lab.local` — FreeIPA (IdM) Domain Controller (LDAP + Kerberos + DNS + Dogtag PKI CA)
* **Core Focus:** RHCSA/RHCE-aligned systems administration, SELinux enforcement, LVM & Kerberized NFSv4 storage, PostgreSQL administration & DR, OpenBao secrets management, WireGuard VPN & `firewalld` segmentation, systemd, rootless Podman, k3s container orchestration, Ansible automation, FreeIPA centralized identity & PKI, Nginx TLS reverse proxy, Prometheus/Grafana observability, Alertmanager incident response, Loki centralized logging, host security monitoring (`auditd`/`Fail2ban`/`AIDE`), Proxmox backup/DR, Packer golden images, OpenTofu Infrastructure as Code, and Gitea Actions CI/CD.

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

## Repository Conventions
* **`configs/`, Manifests, Workflows, Playbooks & IaC:** Sanitized production configuration files, systemd units, Quadlets, Gitea Actions workflows, Kubernetes YAML manifests, Ansible playbooks, Packer templates, and OpenTofu HCL files directly from lab servers.
* **`verification-output.txt` & Logs:** Captured command and plan/apply outputs proving service health, persistence, idempotency, recovery validation, and security compliance.
