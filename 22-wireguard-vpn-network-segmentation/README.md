# Lab 22: Remote-Access VPN & Network Segmentation with WireGuard & `firewalld`

## Scenario & Objective
Remote administration of internal infrastructure requires encrypted, authenticated transport without exposing management ports (`SSH`, `Cockpit`, `Grafana`, `Gitea`, `OpenBao`, `Proxmox`) directly to the public internet. This lab replaced an earlier ZeroTier setup with a **WireGuard hub-and-spoke VPN**:

* An **Oracle Cloud** instance acts as the public **hub** (`10.200.0.1/24`, `51820/udp`), since the home network has no inbound port forwarding.
* **`rocky-lab01`** (a Proxmox VM on the home LAN) is a **spoke** (`10.200.0.10/24`). It advertises the home LAN `192.168.1.0/24` to the hub, so remote clients can reach LAN services through it.
* Remote clients (a PC and a phone) connect to the hub and reach `10.200.0.0/24` and, through the spoke, `192.168.1.0/24`.

## Architecture

```
Client (phone / PC) ──WireGuard──► Oracle hub 10.200.0.1 ──WireGuard──► rocky-lab01 10.200.0.10 (LAN 192.168.1.166)
                                                                              │
                                                              masquerade on ens18 ──► 192.168.1.0/24 (FreeIPA 192.168.1.219, Proxmox 192.168.1.50)
```

| Node | Role | Tunnel IP | Public endpoint |
|------|------|-----------|-----------------|
| Oracle VM | Hub | `10.200.0.1/24` | UDP 51820 (VCN ingress) |
| `rocky-lab01` | Spoke, LAN gateway | `10.200.0.10/24` | none (outbound to hub) |
| PC | Client, on home LAN | `10.200.0.2/24` | none (outbound to hub) |
| Phone | Client, mobile data | `10.200.0.3/24` | none (outbound to hub) |

## Configs

* **Hub:** [`configs/wg0.conf.example`](./configs/wg0.conf.example). One `[Peer]` block per spoke or client. The spoke's peer includes `192.168.1.0/24` in `AllowedIPs`, which routes LAN traffic to it.
* **Spoke:** [`configs/rocky-lab01-wg0.conf.example`](./configs/rocky-lab01-wg0.conf.example). No `PostUp`/`PostDown` firewall hooks; see below.
* **Client:** [`configs/client1.conf.example`](./configs/client1.conf.example). Use `10.200.0.0/24` only on a client that is already on the home LAN (the PC). Add `192.168.1.0/24` for clients off-network (the phone).
* **Kernel forwarding:** [`configs/99-wireguard.conf`](./configs/99-wireguard.conf) (`net.ipv4.ip_forward = 1`, needed on both hub and spoke).
* **Service ordering:** [`configs/wg-quick@wg0.service.d/after-firewalld.conf`](./configs/wg-quick@wg0.service.d/after-firewalld.conf) (spoke only).

## Firewall & NAT on the Spoke

The first spoke build attached `wg0` to firewalld from `PostUp`. On reboot, `wg-quick` started before firewalld answered on D-Bus, so the zone step failed and `wg-quick` removed `wg0`. The fix was to make the rules permanent and drop the hooks, so WireGuard doesn't call firewalld at boot:

```bash
sudo firewall-cmd --permanent --zone=trusted --add-source=10.200.0.0/24
sudo firewall-cmd --permanent --zone=public --add-masquerade
sudo firewall-cmd --reload
```

Trusting by source means `wg0` doesn't need a zone of its own, so `firewall-cmd --get-zone-of-interface=wg0` returns "no zone" and that is expected.

## Verification

Run on `rocky-lab01` after a reboot:

```bash
sudo wg show wg0 latest-handshakes      # recent timestamp for the hub key
sudo firewall-cmd --zone=public --query-masquerade   # yes
```

Run on the hub:

```bash
sudo wg show wg0          # latest handshake for each peer
ping -c 3 192.168.1.50    # Proxmox, reached through the spoke
ping -c 3 192.168.1.219   # FreeIPA
```

From the PC, `https://192.168.1.50:8006` loads with the tunnel active.

### Phone SSH to the Pi 5 through the hub

Tested from a phone on mobile data with Wi-Fi off and `192.168.1.0/24` in its `AllowedIPs`. The Pi 5 accepted the phone's key, and the connection showed up in the journal from `192.168.1.166`, rocky-lab01's LAN address.

The masquerade on rocky-lab01 is what makes this work. The Pi's ufw allows SSH only from `192.168.1.0/24`, so a tunnel connection that reached the Pi with its `10.200.0.x` source would be blocked. If SSH through the tunnel stops working, check `sudo firewall-cmd --zone=public --query-masquerade` on rocky-lab01 first.

## Issues Found & Fixed

* **Spoke WireGuard fails on boot.** `wg-quick` ran its firewalld PostUp before firewalld was ready, so `wg0` was removed. Fixed with the permanent rules above and the service-ordering drop-in.
* **PC routing into the tunnel.** The PC's tunnel included `192.168.1.0/24`, so Windows sent LAN traffic for Proxmox into the tunnel. Fixed by limiting the PC's `AllowedIPs` to `10.200.0.0/24`.
* **Phone DNS.** The phone's tunnel needs `DNS = 192.168.1.219` to resolve `rocky-idm01.lab.local`, because the FreeIPA web UI redirects to that hostname.

## Proof of Work
* **Sanitized configs & sysctl:** [`configs/`](./configs/)
* **Interface, kernel module, firewalld & socket verification (earlier single-gateway capture):** [`verification-output.txt`](./verification-output.txt). This file predates the hub design and should be replaced with a fresh capture from the hub and spoke.
