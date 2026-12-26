# Lab 25: TP-Link TL-SG108E Managed Switch & VLAN Preparation

## Scenario & Objective
A TP-Link TL-SG108E (8-port Easy Smart managed switch, hardware 6.0, firmware 1.0.0 build 20250710) was added to the home LAN. The aim is to secure the switch, document its port layout, and route VLANs through OPNsense running on the Lenovo M93p (`pve-fw01`) using a router-on-a-stick design.

VLANs 10, 20, 30 and 40 are created, and the switch trunk to the M93p is in place. VLAN 10 is live on the M93p (Proxmox management and the OPNsense LAN). OPNsense now routes VLANs 20, 30 and 40 (VLAN devices, addresses, DHCP, DNS and firewall rules are configured), The main PC's USB adapter is the first device on VLAN 30 (port 4), and it has internet access. The live test with a server device on VLAN 20 is still pending.

## Architecture
### Management
| Setting | Value |
|---------|-------|
| Management address | `192.168.1.250/24` (static) |
| Default gateway | `192.168.1.1` |
| Access | Web UI over `http://` (not HTTPS) |
| Admin password | Changed from the default; stored in the password manager |

The switch was first reachable at its factory default `192.168.0.1`. It was moved to the home LAN so the web UI works from the PC. Its address was found with the TP-Link Easy Smart Configuration Utility, because the Starlink app's address for it was out of date. The switch was later factory-reset and reconfigured, so the settings below reflect the reset state.

### Port Map
| Port | Device | Current VLAN | Notes |
|------|--------|--------------|-------|
| 1 | Main PC, built-in Intel adapter (`Ethernet`, `10.0.0.2/24`) | VLAN 10 untagged, PVID 10 | Admin path to Proxmox and OPNsense. Verified: pings to `10.0.0.1` and `10.0.0.10` reply. PVID not yet re-checked by screenshot. |
| 2 | Mac Mini (streaming PC) | VLAN 1 untagged | Still on the house LAN. Link shows 100Full, so check the cable. Move to VLAN 30 later, with the longer cable. Don't disrupt streaming. |
| 3 | Proxmox laptop | VLAN 1 untagged | Not re-verified by screenshot |
| 4 | Main PC, USB adapter (Realtek, `Ethernet 3`, `10.0.30.101` by DHCP) | VLAN 30 untagged, PVID 30 | Gaming and everyday traffic. Default route via `10.0.30.1`, verified. Not in VLANs 1, 10, 20 or 40. |
| 5 | M93p `pve-fw01` (`nic1`, `vmbr0`) | VLAN 10 untagged, PVID 10; VLANs 20, 30, 40 tagged | Trunk. Do not untag VLAN 10 or change its PVID. Not in VLAN 1. PVID not yet re-checked by screenshot. |
| 6 | Raspberry Pi 400 | VLAN 1 untagged | Move to VLAN 20 later |
| 7 | Raspberry Pi 5 | VLAN 1 untagged | Move to VLAN 20 later |
| 8 | Starlink router, port 1 | VLAN 1 untagged | Do not change until OPNsense is routing. |

The M93p's WAN goes out a separate USB adapter (`nic0`), which is cabled to Starlink port 2. It does not use switch port 8.

### VLAN Table
| VLAN ID | Name | Subnet | OPNsense address | DHCP pool | Ports | Purpose |
|---------|------|--------|------------------|-----------|-------|---------|
| 1 | Default | `192.168.1.0/24` (house LAN) | n/a | n/a | 2, 3, 4, 6, 7, 8 untagged | Current network. Leave as is. |
| 10 | Management | `10.0.0.0/24` | `10.0.0.1` (OPNsense LAN) | n/a | 1, 5 untagged | Switch admin, Proxmox web UI, OPNsense GUI |
| 20 | Servers | `10.0.20.0/24` | `10.0.20.1` | `10.0.20.100-200` | 5 tagged | Pi 5, Pi 400, rocky-lab01, Proxmox VMs |
| 30 | Clients | `10.0.30.0/24` | `10.0.30.1` | `10.0.30.100-200` | 4 untagged; 5 tagged | PC (USB adapter), Mac Mini later, wired clients |
| 40 | Guests | `10.0.40.0/24` | `10.0.40.1` | `10.0.40.100-200` | 5 tagged | Guest devices. Internet only. |

Port 5 is the M93p trunk, tagged on VLANs 20, 30 and 40. Port 4 is untagged on VLAN 30 only, for the PC's USB adapter. Port 1 is the PC's admin link on VLAN 10. Ports 2 and 3 stay on VLAN 1.

### OPNsense Configuration (VM 100, OPNsense 26.7)
The trunk NIC is `net2` (`vtnet2`, tagged 20, 30 and 40 on `vmbr0`). The LAN is `vtnet0` and the WAN is `vtnet1`.

| OPNsense interface | Device | Parent / tag | Address |
|--------------------|--------|--------------|---------|
| `lan` | `vtnet0` | VLAN 10 untagged | `10.0.0.1/24` |
| `wan` | `vtnet1` | vmbr1 (USB adapter) | DHCP |
| `opt2` SERVERS | `vlan01` | `vtnet2`, tag 20 | `10.0.20.1/24` |
| `opt3` CLIENTS | `vlan02` | `vtnet2`, tag 30 | `10.0.30.1/24` |
| `opt4` GUESTS | `vlan03` | `vtnet2`, tag 40 | `10.0.40.1/24` |

Gateway rules on the VLAN interfaces are disabled, so OPNsense does not try to use them as a default route.

**DHCP (Services → Kea DHCP → Kea DHCPv4):** enabled on all three VLAN interfaces. Each subnet hands out the pool above. Routers and DNS servers are set explicitly to the VLAN's `.1` address (auto-collect of option data is unticked).

**DNS (Services → Unbound DNS → General):** enabled, port 53, listening on CLIENTS, GUESTS, LAN and SERVERS.

**Outbound NAT (Firewall → NAT → Source NAT):** Automatic Source NAT rule generation. The generated rule translates the LAN, SERVERS, CLIENTS and GUESTS networks to the WAN address.

**Firewall rules:** the three VLAN interfaces share this order:

1. Pass, TCP/UDP, source the VLAN net, destination This Firewall, port 53 (DNS to the gateway only)
2. CLIENTS only: pass ICMP echo, source the VLAN net, destination This Firewall (ping the gateway)
3. Block, any, source the VLAN net, destination `10.0.0.0/8` (no access to the Proxmox, OPNsense LAN and other 10.x networks)
4. Block, any, source the VLAN net, destination `192.168.0.0/16` (no access to the house LAN or Starlink)
5. Block, TCP, source the VLAN net, destination This Firewall, ports SSH, HTTP and HTTPS (no management access)
6. Pass, any, source the VLAN net, destination any (internet)

All three were checked from the shell with `sudo pfctl -sr | grep vlan0` (see `verification-output.txt`). The DHCP pass rules above them in that output are added by OPNsense.

Firewall policy: VLANs 20, 30 and 40 reach the internet only, not each other or the lab.

## Implementation Summary
1. Found the switch with the TP-Link Easy Smart Configuration Utility (Scan).
2. Logged in and changed the admin password.
3. Changed the management address from `192.168.0.1` to `192.168.1.250`: **System → IP Setting**, DHCP set to Disable, then the static IP, mask, and gateway entered.
4. Reached the web UI at `http://192.168.1.250` (HTTPS isn't served).
5. Created VLANs 10, 20, 30, and 40 under **VLAN → 802.1Q VLAN**, with port 4 tagged.
6. Set the PVID for ports 1 and 5 to 10 under **VLAN → 802.1Q VLAN → PVID Setting**.
7. Moved the M93p to port 5 (VLAN 10 untagged) and the PC to port 1 (VLAN 10 untagged).
8. Confirmed the M93p management address `10.0.0.10` and OPNsense `10.0.0.1` reply from the PC, and that the Proxmox web UI loads after a reboot.
9. Set port 5 to tagged on VLANs 20, 30 and 40, and removed ports 1 and 5 from VLAN 1. Confirmed in the VLAN table screenshot.
10. Added the `net2` trunk NIC to VM 100 and confirmed `vtnet2` appears in OPNsense, with `tap100i2` on `vmbr0` carrying tags 20, 30 and 40.
11. Created VLAN devices `vlan01`, `vlan02` and `vlan03` (tags 20, 30, 40 on `vtnet2`) and assigned them as SERVERS, CLIENTS and GUESTS, each on `.1/24`.
12. Enabled Kea DHCPv4 on the three VLANs, with a subnet and pool for each.
13. Enabled Unbound on the VLAN interfaces. A lookup via `10.0.20.1` returned an answer. That check ran from OPNsense itself, so it does not prove a VLAN device can reach DNS.
14. Added the firewall rules to SERVERS, CLIENTS and GUESTS (see above) and applied them.
15. Split the PC across two adapters. The built-in Intel adapter (port 1, VLAN 10, `10.0.0.2/24`) is the admin path. The USB Realtek adapter (port 4, VLAN 30) gets DHCP from Kea. Verified: admin pings reply, the USB adapter gets `10.0.30.101`, `1.1.1.1` and `google.com` reply, and Windows routes internet traffic through the USB adapter (metric 25, against Wi-Fi at 30).
16. Added a persistent host route on the PC so the switch page is reached through OPNsense (see Problems Hit and Fixes).

## Problems Hit and Fixes
* **Admin over the USB adapter.** An earlier attempt to put admin on the USB adapter on port 1 failed to reach `10.0.0.1`. The cause was not found, and the layout was kept as it is now.
* **Switch page unreachable from the PC.** Reached the switch management page from the PC over the admin path. Windows sent `192.168.1.250` out `Ethernet 3` (the USB adapter, default route `10.0.30.1`), even with a `192.168.1.0/24` route on Wi-Fi, so pings timed out. The cause was not found. Workaround: a persistent host route on the PC, `route add 192.168.1.250 mask 255.255.255.255 10.0.0.1 if 6 -p`, so the switch is reached through OPNsense. Verified: the switch page loads and logs in, and `1.1.1.1` still goes out `Ethernet 3` via `10.0.30.1`. Other house-LAN hosts need their own `/32` routes through `10.0.0.1`. Do not add another `/24`. Nothing on the switch or OPNsense was changed for this.

## Rules For Future Changes
- **Never change port 8 or VLAN 1** until OPNsense is routing. Port 8 is the only link to the router.
- **Check the Easy Smart utility's Scan** if the web UI stops responding. The switch's IP is recoverable that way.
- **Keep a monitor or second access route** before changing the switch's management VLAN (the Pi 5 lockout is the reason).
- **Save each change, then check traffic** from the PC before the next step.
- **Port 5 is the M93p.** Do not untag VLAN 10 on port 5 or change its PVID. That cuts off Proxmox management.
- **Use a rollback timer** for any change to `/etc/network/interfaces` on `pve-fw01`, and keep a backup copy of the file before editing it.

## Proof of Work
[`verification-output.txt`](./verification-output.txt): `pve-fw01` address and bridge VLANs, and the OPNsense firewall rules on the three VLANs. `nic1` carries VLAN 10 untagged and allows 2-4094 tagged, so the switch is what limits the trunk to 20, 30 and 40. The other results above were checked by hand and by screenshot.

## Follow-Ups
1. **Done:** port 5 trunk (VLANs 20, 30, 40 tagged; VLAN 10 untagged; not in VLAN 1).
2. **Done:** OPNsense VLAN devices, addresses, Kea DHCP, Unbound, outbound NAT and firewall rules for SERVERS, CLIENTS and GUESTS.
3. **Test:** move one device onto a VLAN 20 port. Port 4 is now the PC's USB adapter, so use a free port or move a device first. Confirm it gets a `10.0.20.x` lease, internet works, DNS works from the device, and it cannot reach `10.0.0.10`, `10.0.0.1` or `192.168.1.1`. The gateway `10.0.20.1` does not answer ping, because it falls in the blocked 10.0.0.0/8 range. DNS to it still works.
4. **Move devices:** Pi 5, Pi 400 and rocky-lab01 to VLAN 20. PC and Mac Mini to VLAN 30. One at a time, with a check after each.
5. **Port 4:** done. It carries the PC's USB adapter on VLAN 30 untagged only.
6. **Later:** LAN and WAN firewall review, Unbound DNSBL, and split DNS for `ajhomelab.com`.
7. **Record** the final state in this README.

### Status
- [x] Switch reachable and admin password changed
- [x] Management address set to `192.168.1.250`
- [x] VLANs 10, 20, 30, 40 created (port 4 tagged)
- [x] VLAN 1 confirmed unchanged; internet and LAN verified
- [x] M93p on port 5 with VLAN 10 untagged, PVID 10; reboot test passed
- [x] Port 5 trunk for VLANs 20, 30, 40 (confirmed by VLAN table screenshot)
- [x] OPNsense VLAN devices `vlan01`, `vlan02`, `vlan03` with addresses `10.0.20.1`, `10.0.30.1`, `10.0.40.1`
- [x] Kea DHCP pools for VLANs 20, 30, 40
- [x] Unbound listening on SERVERS, CLIENTS and GUESTS
- [x] Outbound NAT on Automatic, covering all three VLANs
- [x] Firewall rules on SERVERS, CLIENTS and GUESTS (all three checked from the shell)
- [x] PC split: built-in Intel on port 1 (admin, VLAN 10), USB Realtek on port 4 (VLAN 30, DHCP, internet verified)
- [ ] Live test: one device on a VLAN port (DHCP, internet, DNS, blocked access to the lab and house LAN)
- [ ] Devices moved onto VLANs

### Cutover record (2026-12-27)

Status: Phase 0 (read-only) in progress. Nothing on the switch, OPNsense, the Pis, the Mac or the Starlink link has been changed.

**Upstream (WAN)**
- Starlink feed: switch port 8, 1000Full, no errors. Starlink router at `192.168.1.1`.
- M93p WAN is `vmbr1` on `nic0` (USB Ethernet, driver `cdc_ncm`). It shows NO-CARRIER because no cable is attached. OPNsense shows WAN as up because it has a static address (`192.168.1.190`), not because the link is up.
- Result: OPNsense has no working upstream. The gaming PC reaches the internet over Wi-Fi, through a route-metric workaround.

**Device map (from command output)**

| Device | Switch port (per chat) | Current address | MAC | Planned VLAN |
|--------|------------------------|-----------------|-----|--------------|
| Admin PC, built-in Intel | 1 | `10.0.0.2/24` (static) | n/a | 10 (unchanged) |
| Mac Mini | 2 | `en0` `192.168.1.29`; Wi-Fi `en1` `192.168.1.196` | not recorded | 30 |
| Proxmox laptop | 3 | `192.168.1.50` | not recorded | stays on VLAN 1 for now |
| M93p (`pve-fw01`) | 4 (see conflict 1) | `10.0.0.10/24` on `vmbr0` | n/a | 10 untagged, 20/30/40 tagged |
| Gaming PC, Realtek USB | 5 (see conflict 1) | DHCP `10.0.30.102` | `00:e0:4c:68:00:78` | 30 |
| Pi 400 (`ajhomelab-node2`) | 6 | `eth0` `192.168.1.209` (static, netplan) | `e4:5f:01:9d:22:24` | 20 |
| Pi 5 (`raspberrypi`) | 7 | `eth0` `192.168.1.75` (DHCP, NetworkManager `Wired connection 1`) | `2c:cf:67:1f:d9:5c` | 20 |
| Starlink router | 8 | `192.168.1.1` | n/a | 1 (unchanged until OPNsense routes) |
| Switch management | n/a | `192.168.1.250` (HTTP only) | n/a | 1 (unchanged) |

**Conflicts to resolve before any VLAN change**
1. **Ports 4 and 5.** The chat says port 4 is the M93p and port 5 is the gaming PC. The port map above says port 4 is the PC's USB adapter on VLAN 30 and port 5 is the M93p trunk. One of these is out of date. Check the switch's port and VLAN pages before anything moves.
2. **Kea pools (resolved 2026-12-27).** Kea DHCPv4 Subnets shows all three: SERVERS `10.0.20.0/24` pool `10.0.20.100-10.0.20.200`, CLIENTS `10.0.30.0/24` pool `10.0.30.100-10.0.30.200`, GUESTS `10.0.40.0/24` pool `10.0.40.100-10.0.40.200`. The earlier "CLIENTS only" reading was wrong. No reservations exist yet.
3. **Gaming PC address.** The README says `10.0.30.101`. The current lease is `10.0.30.102`.

**Planned changes (not yet approved)**
- Pi 400 and Pi 5: SERVERS VLAN 20, DHCP reservations on the MACs above, at addresses outside the pool. Pi 400 switches from static to DHCP; it is changed in netplan with `netplan try`, so it rolls back if the connection drops.
- Mac Mini: CLIENTS VLAN 30, DHCP reservation outside `10.0.30.100-200`. Changed last, and not during a stream.
- Exact addresses are chosen once the pools are confirmed.

**Open checks**
- Whether Wi-Fi devices on `192.168.1.x` need the Starlink router once the cutover is done.
- The admin PC's port 1 is untagged on `10.0.0.0/24`, while OPNsense's LAN is VLAN 10 on the same bridge. Confirm the switch and Proxmox agree before changing port 1 or 5.
- Switch VLAN membership and PVID screenshots for ports 1 to 8.
- rocky-lab01 and `~/.ssh` references to the old Pi addresses (file names only).

**Rollback**
- Current state: Starlink on port 8, so the house LAN is working. Nothing needs undoing yet.
- For each device: restore its saved network config and move it back to VLAN 1.
- Gaming PC: restore Ethernet 3 metric to 5 once wired works (`Set-NetIPInterface -InterfaceIndex 36 -InterfaceMetric 5`).

### Related
- Lab 22, WireGuard VPN and segmentation: the remote-access path to the LAN
