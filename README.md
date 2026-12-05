# Enterprise Linux & Proxmox Homelab

A hands-on multi-node infrastructure lab built on **Proxmox VE** using **Rocky Linux**, designed to simulate real-world Enterprise Linux administration, identity management, security hardening, storage architecture, automation, and observability.

## Lab Architecture
* **Hypervisor:** Proxmox VE (`q35` chipset, OVMF UEFI, VirtIO paravirtualized drivers)
* **Nodes:**
  * `rocky-lab01.lab.local` — Compute/Application Server, Ansible Control Node & Observability Hub
  * `rocky-nfs01.lab.local` — Centralized Kerberized NFSv4 Storage Server
  * `rocky-idm01.lab.local` — FreeIPA (IdM) Domain Controller (LDAP + Kerberos + DNS)
* **Core Focus:** RHCSA/RHCE-aligned systems administration, SELinux enforcement, LVM & Kerberized NFSv4 storage, systemd, rootless Podman, Ansible automation, FreeIPA centralized identity, and Prometheus/Grafana observability.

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
| 09 | [Kerberized NFSv4 (`sec=krb5p`)](./09-kerberized-nfsv4-storage/) | `ipa-getkeytab`, `krb5.keytab`, `sec=krb5p`, encrypted NFSv4 | Completed |
| 10 | [Central Observability](./10-central-observability-prometheus-grafana/) | `prometheus`, `grafana`, `node_exporter`, Ansible, Podman Quadlets | Completed |

## Repository Conventions
* **`configs/` & Playbooks:** Sanitized production configuration files, systemd units, Quadlets, and Ansible playbooks directly from lab servers.
* **`verification-output.txt`**: Captured command outputs proving service health, persistence, idempotency, and security compliance.
