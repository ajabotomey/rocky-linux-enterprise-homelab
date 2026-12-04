# Lab 01: Offline Local DNF Repository

## Scenario and Objective
Production enterprise servers frequently operate in air-gapped or restricted networks without direct internet access. In this lab, I configured a Rocky Linux server to persistently mount a local DVD ISO and serve signed RPM packages from local `BaseOS` and `AppStream` repositories.

## Architecture and Tools
* **Hypervisor:** Proxmox VE (`rocky-lab01` linked clone)
* **Storage / Mount:** ISO9660 virtual block device (`/dev/sr0/`) mounted via `/etc/fstab`
* **Package Manager:** `dnf` with GPG signature validation (`gpgcheck=1`)

## Implementation Summary
1. ** Persistent Mount:** Created `/mnt/rocky-dvd` and configured `/etc/fstab` with `ro,nofall` mount options so boot is never blocked if media is detached.
2. **Repository Definition:** Created [`configs/local-dvd.repo`](./configs/local-dvd.repo) referencing `file:///mnt/rocky-dvd/BaseOS` and `file:///mnt/rocky-dvd/AppStream`.
3. **Offline Validation:** Disabled all remote repositories (`--disable-repo="*"`) and installed `git` and `tmux` exclusively from local media.

## Proof of Work
* **Config File:** [`configs/local-dvd.repo`](./configs/local-dvd.repo)
* **Command Output:** [`verification-output.txt`](./verification-output.txt)

## Key Enterprise Takeaways
* **Boot Resilience:** Omitting `nofall` on removable or network mounts in `/etc/fstab` can drop a production server into emergency mode during reboot
* **Supply Chain Security:** Keeping `gpgcheck=1` enabled ensures RPM packages are cryptographically verified against Rocky Linux's official GPG key even when installed from local media
