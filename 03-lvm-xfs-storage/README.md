# Lab 03: LVM Storage Pooling & Live XFS Filesystem Expansion

## Scenario & Objective
Enterprise workloads require flexible storage that can scale dynamically without service downtime. In this lab, I hot-added two virtual SCSI disks in Proxmox, pooled them into an LVM Volume Group, formatted a Logical Volume with XFS, configured persistent UUID-based mounting, and performed an online filesystem expansion while verifying data integrity.

## Storage Architecture
* **Block Devices:** Two 5 GiB VirtIO SCSI disks (`/dev/sdb`, `/dev/sdc`) hot-plugged via Proxmox VE
* **LVM Stack:** Physical Volumes (`/dev/sdb`, `/dev/sdc`) → Volume Group (`vg_appdata`, ~10 GiB) → Logical Volume (`lv_data`, expanded from 6 GiB to 9 GiB)
* **Filesystem & Mounting:** XFS mounted at `/mnt/appdata` via UUID in `/etc/fstab`

## Implementation Summary
1. **Storage Provisioning:** Initialized PVs (`pvcreate`), pooled into `vg_appdata` (`vgcreate`), and carved out a 6 GiB `lv_data` volume (`lvcreate`).
2. **Persistence:** Formatted with `mkfs.xfs` and configured `/etc/fstab` using the volume's UUID (`blkid`) so mounts survive device re-enumeration across reboots.
3. **Zero-Downtime Expansion:** Wrote a 500 MiB test file with a SHA-256 checksum, then expanded the logical volume and XFS filesystem simultaneously (`lvextend -r -L +3G`) without unmounting.

## Proof of Work
* **Fstab Configuration:** [`configs/fstab`](./configs/fstab)
* **LVM & Checksum Verification:** [`verification-output.txt`](./verification-output.txt)

## Key Enterprise Takeaways
* **Mount by UUID:** Kernel device names (`/dev/sdb`, `/dev/sdc`) can shift when hardware changes; mounting by `UUID=` in `/etc/fstab` guarantees consistent boot mounts.
* **XFS Constraints:** XFS supports fast online expansion (`xfs_growfs` / `lvextend -r`), but **cannot be shrunk**—always allocate conservatively first and grow as demand increases.
