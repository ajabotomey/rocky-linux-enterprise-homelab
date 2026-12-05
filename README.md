# Enterprise Linux & Proxmox Homelab

A hands-on infrastructure lab built on **Proxmox VE** using **Rocky Linux**, designed to simulate real-world Enterprise Linux administration, security hardening, storage management, and automation.

## Lab Architecture
* **Hypervisor:** Proxmox VE (`q35` chipset, OVMF UEFI, VirtIO paravirtualized drivers)
* **Base OS:** Rocky Linux (cloned from a sysprepped golden template with `qemu-guest-agent`)
* **Core Focus:** RHCSA-aligned systems administration, SELinux enforcement, LVM storage, systemd, and multi-node enterprise services.

## Completed Labs & Skills Matrix

| # | Lab Module | Key Technologies & Commands | Status |
| :--- | :--- | :--- | :--- |
| 00 | Proxmox Golden Template | `qemu-guest-agent`, `machine-id` reset, Proxmox Linked Clones | Completed |
| 01 | [Offline Local DNF Repository](./01-local-dnf-repository/) | `dnf`, `/etc/fstab`, ISO9660 mounts, GPG verification | Completed |
| 02 | [SELinux & Apache Web Hosting](./02-selinux-apache-web/) | `httpd`, `firewalld`, `semanage fcontext`, `restorecon`, `ausearch` | Completed |
| 03 | [LVM Storage | 03 | LVM Storage & Live Expansion | `pvcreate`, `vgcreate`, `lvcreate`, `lvextend -r`, XFS | Planned | Live Expansion](./03-lvm-xfs-storage/) | `pvcreate`, `vgcreate`, `lvcreate`, `lvextend -r`, XFS | Completed |
| 04 | Custom Systemd Units & Cockpit | `systemctl`, `journalctl`, `.service` & `.timer` units, Cockpit | Planned |
| 05 | Rootless Containers (Podman) | `podman`, `loginctl enable-linger`, container systemd units | Planned |

## Repository Conventions
* **`configs/`**: Sanitized production configuration files directly from lab servers.
* **`verification-output.txt`**: Captured command outputs proving service health, persistence, and security compliance.
