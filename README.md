# Enterprise Linux & Proxmox Homelab

A hands-on infrastructure lab built on **Proxmox VE** using **Rocky Linux**, designed to simulate real-world Enterprise Linux administration, security hardening, storage management, and automation.

## Lab Architecture
* **Hypervisor:** Proxmox VE (q35 chipset, OVMF UEFI, VirtIO paravirtualized drivers)
* **Base OS:** Rocky Linux (cloned from a custom golden template with `qemu-guest-agent`)
* **Core Focus:** RHCSA-aligned systems administration, SELinux enforcement, LVM storage, systemd, and multi-node infrastructure.

## Completed Labs & Skills Matrix

| # | Lab Module | Key Technologies & Commands | Status |
| :--- | :--- | :--- | :--- |
| 00 | [Proxmox Golden Template](./00-proxmox-vm-template/) | `qemu-guest-agent`, `machine-id` reset, Proxmox Linked Clones | Completed |
| 01 | [Offline Local DNF Repository](./01-local-dnf-repository/) | `dnf`, `/etc/fstab`, ISO9660 mounts, GPG verification | Completed |
| 02 | SELinux & Apache Web Hosting | `httpd`, `firewalld`, `semanage fcontext`, `restorecon`, `ausearch` | Planned |
| 03 | LVM Storage & Live Expansion | `pvcreate`, `vgcreate`, `lvcreate`, `lvextend -r`, XFS | Planned |
| 04 | Custom Systemd Units & Cockpit | `systemctl`, `journalctl`, `.service` & `.timer` units, Cockpit | Planned |
