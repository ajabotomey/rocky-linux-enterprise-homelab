# Enterprise Linux & Proxmox Homelab

A hands-on multi-node infrastructure lab built on **Proxmox VE** using **Rocky Linux**, designed to simulate real-world Enterprise Linux administration, security hardening, storage management, and automation.

## Lab Architecture
* **Hypervisor:** Proxmox VE (`q35` chipset, OVMF UEFI, VirtIO paravirtualized drivers)
* **Nodes:** `rocky-lab01` (Application/Compute & Ansible Control Node), `rocky-nfs01` (Centralized Storage Server)
* **Core Focus:** RHCSA/RHCE-aligned systems administration, SELinux enforcement, LVM & NFSv4 storage, systemd, containers, and Ansible automation.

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

## Repository Conventions
* **`configs/` & Playbooks:** Sanitized production configuration files, systemd units, Quadlets, and Ansible playbooks directly from lab servers.
* **`verification-output.txt`**: Captured command outputs proving service health, persistence, idempotency, and security compliance.
