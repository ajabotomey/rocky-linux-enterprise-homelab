# Lab 22: Remote-Access VPN & Network Segmentation with WireGuard & `firewalld`

## Scenario & Objective
Remote administration of internal infrastructure requires encrypted, authenticated transport without exposing management ports (`SSH`, `Cockpit`, `Grafana`, `Gitea`, `OpenBao`, `Proxmox`) directly to the public internet. In this lab, I configured `rocky-lab01` as an in-kernel **WireGuard** VPN gateway (`10.200.0.1/24` on `51820/udp`), enabled IPv4 packet forwarding, isolated VPN traffic into `firewalld`'s `trusted` zone with NAT masquerading on `public`, and provisioned a split-tunnel client profile pointing DNS to our **FreeIPA** server (`192.168.1.219`).

## VPN & Segmentation Architecture
* **In-Kernel WireGuard Gateway ([`configs/wg0.conf.example`](./configs/wg0.conf.example)):** Runs natively via the Linux `wireguard` kernel module (`wg-quick@wg0`) with Curve25519 keypairs, consuming negligible memory while terminating encrypted tunnels on `51820/udp`.
* **Zone-Based Firewall Segmentation & NAT:** `PostUp`/`PostDown` hooks dynamically attach `wg0` to `firewalld`'s `trusted` zone and enable masquerading on `public` alongside persistent `net.ipv4.ip_forward = 1` ([`configs/99-wireguard.conf`](./configs/99-wireguard.conf)).
* **Split-Tunnel Client & Internal DNS Integration ([`configs/client1.conf.example`](./configs/client1.conf.example)):** Routes strictly `10.200.0.0/24` and `192.168.1.0/24` over the tunnel while setting FreeIPA (`192.168.1.219`) as DNS so internal FQDNs (`grafana.lab.local`, `git.lab.local`) resolve seamlessly.

## Proof of Work
* **Sanitized Server/Client Configs & Sysctl:** [`configs/wg0.conf.example`](./configs/wg0.conf.example), [`configs/client1.conf.example`](./configs/client1.conf.example), [`configs/99-wireguard.conf`](./configs/99-wireguard.conf)
* **Interface, Kernel Module, Firewalld & Socket Verification:** [`verification-output.txt`](./verification-output.txt)
