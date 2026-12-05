# Lab 06: Multi-Node NFSv4 Shared Storage

## Scenario & Objective
Enterprise environments decouple compute from storage by serving centralized filesystems over the network. In this lab, I provisioned a second Rocky Linux server (`rocky-nfs01`) from my Proxmox golden template, exported a shared directory restricted by client IP over NFSv4, secured it with `firewalld`, and configured a resilient, network-aware mount on `rocky-lab01`.

## Multi-Node Architecture
* **Storage Server (`rocky-nfs01`):** Exports `/srv/nfs/shared` via `nfs-server` (`nfs-utils`) with `firewalld` permitting `nfs` (TCP/2049)
* **Compute Client (`rocky-lab01`):** Mounts `rocky-nfs01:/srv/nfs/shared` at `/mnt/nfs-shared` via `nfs4`

## Implementation Summary
1. **Multi-Node Provisioning:** Cloned `rocky-nfs01` from `rocky-template` in Proxmox and configured consistent FQDN hostnames (`hostnamectl`) and `/etc/hosts` name resolution across both nodes.
2. **NFSv4 Export Hardening:** Scoped `/etc/exports` exclusively to `rocky-lab01`'s IP address (`rw,sync,no_subtree_check`) and opened only the `nfs` service in `firewalld`.
3. **Boot-Safe Client Mounting:** Configured `/etc/fstab` with `_netdev` and `nofail` options so `systemd` orders the mount after network initialization without risking boot stalls if the storage server is unreachable.

## Proof of Work
* **NFS Server `/etc/exports`:** [`configs/nfs01-exports`](./configs/nfs01-exports)
* **NFS Client `/etc/fstab`:** [`configs/lab01-fstab`](./configs/lab01-fstab)
* **Cross-Node Verification Output:** [`verification-output.txt`](./verification-output.txt)
