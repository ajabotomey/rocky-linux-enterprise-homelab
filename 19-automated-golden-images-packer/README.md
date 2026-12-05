# Lab 19: Automated Golden Image Pipeline with HashiCorp Packer & Kickstart

## Scenario & Objective
Building base VM templates manually in Proxmox VE introduces configuration drift and slows down infrastructure scaling. In this lab, I built an automated, repeatable golden image pipeline using **HashiCorp Packer** (`proxmox-iso` builder) and a **Rocky Linux 10.3 Kickstart (`ks.cfg`)** configuration to provision, update, generalize, and convert VM `9101` (`rocky-10-packer-template`) into a Cloud-Init-ready Proxmox template with zero manual intervention.

## Image Build Architecture
* **Unattended Kickstart Installation ([`http/ks.cfg`](./http/ks.cfg)):** Served over Packer's ephemeral HTTP server (`8802/tcp`), automating LVM disk partitioning, SELinux enforcing mode, `sshd` firewall rules, and package installation (`@^minimal-environment`, `qemu-guest-agent`, `cloud-init`, `cloud-utils-growpart`).
* **GRUB 2.12 Boot Automation ([`rocky-golden.pkr.hcl`](./rocky-golden.pkr.hcl)):** Uses VNC boot keystrokes (`e` → `<down><down><end>` → `inst.text inst.ks=...` → `<f10>`) to pass the Kickstart URL directly to the Rocky Linux 10.3 installer kernel.
* **Shell Provisioner & Sysprep Generalization:** Runs `dnf update -y`, resets `/etc/machine-id` and `/var/lib/dbus/machine-id`, removes ephemeral SSH host keys, cleans `cloud-init` logs, and converts VM `9101` into a Proxmox VE template ready for OpenTofu cloning.

## Proof of Work
* **Packer HCL Templates & Kickstart:** [`rocky-golden.pkr.hcl`](./rocky-golden.pkr.hcl), [`variables.pkr.hcl`](./variables.pkr.hcl), [`http/ks.cfg`](./http/ks.cfg)
* **Validation, Firewall & Service Restoration Output:** [`verification-output.txt`](./verification-output.txt)
