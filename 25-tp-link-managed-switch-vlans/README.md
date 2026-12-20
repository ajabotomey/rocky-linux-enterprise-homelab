# Lab 25: TP-Link TL-SG108E Managed Switch & VLAN Preparation

## Scenario & Objective
A TP-Link TL-SG108E (8-port Easy Smart managed switch, hardware 6.0, firmware 1.0.0 build 20250710) was added to the home LAN. The aim is to secure the switch, document its port layout, and prepare VLANs that OPNsense will route once it runs on the Lenovo M93p.

VLANs are not routed yet. The current router can't route between VLANs, so the VLANs stay inert until OPNsense takes over routing. This lab only creates them without assigning any traffic.

## Current State

### Management
| Setting | Value |
|---------|-------|
| Management address | `192.168.1.250/24` (static) |
| Default gateway | `192.168.1.1` |
| Access | Web UI over `http://` (not HTTPS) |
| Admin password | Changed from the default; stored in the password manager |

The switch was first reachable at its factory default `192.168.0.1`. It was moved to the home LAN so the web UI works from the PC. Its address was found with the TP-Link Easy Smart Configuration Utility, because the Starlink app's address for it was out of date.

### Port Map
| Port | Device | Current VLAN | Notes |
|------|--------|--------------|-------|
| 1 | Main PC | VLAN 1 untagged | |
| 2 | Mac Mini | VLAN 1 untagged | |
| 3 | Free | VLAN 1 untagged | |
| 4 | Free | VLAN 1 untagged; tagged on VLANs 10, 20, 30, 40 | Holds the VLAN memberships so they can be saved. Nothing connected. |
| 5 | Free, planned for Proxmox laptop | VLAN 1 untagged | Move to VLAN 20 once OPNsense routes |
| 6 | Raspberry Pi 400 | VLAN 1 untagged | Move to VLAN 20 later |
| 7 | Raspberry Pi 5 | VLAN 1 untagged | Move to VLAN 20 later |
| 8 | Uplink to Starlink router | VLAN 1 untagged | Becomes the tagged trunk to OPNsense. Don't change until OPNsense is in place. |

### VLAN Table
| VLAN ID | Name | Ports | Purpose |
|---------|------|-------|---------|
| 1 | Default | Ports 1–8 untagged | Current network. Leave as is. |
| 10 | Management | Port 4 tagged | Switch and OPNsense admin, Proxmox web UI |
| 20 | Servers | Port 4 tagged | Pi 5, Pi 400, rocky-lab01, Proxmox VMs |
| 30 | Clients | Port 4 tagged | PC, Mac Mini, wired clients |
| 40 | Guests | Port 4 tagged | Guest devices, isolated from the rest |

Port 4 is tagged only because a VLAN can't be saved with no ports assigned on this model. Nothing is connected to it, so it carries no traffic.

## Steps Taken
1. Found the switch with the TP-Link Easy Smart Configuration Utility (Scan).
2. Logged in and changed the admin password.
3. Changed the management address from `192.168.0.1` to `192.168.1.250`: **System → IP Setting**, DHCP set to Disable, then the static IP, mask, and gateway entered.
4. Reached the web UI at `http://192.168.1.250` (HTTPS isn't served).
5. Created VLANs 10, 20, 30, and 40 under **VLAN → 802.1Q VLAN**, each with port 4 tagged.
6. Confirmed VLAN 1 still has ports 1–8 untagged, and that the router (`192.168.1.1`), Pi 5 (`192.168.1.75`), and internet all work.

## Rules For Future Changes
- **Never change port 8 or VLAN 1** until OPNsense is routing. That's the only link to the router.
- **Check the Easy Smart utility's Scan** if the web UI stops responding. The switch's IP is recoverable that way.
- **Keep a monitor or second access route** before changing the switch's management VLAN (the Pi 5 lockout is the reason).
- **Save each change, then check traffic** from the PC before the next step.

## Next Steps (after OPNsense is running on the M93p)
1. Set port 8 as a tagged trunk for VLANs 10, 20, 30, and 40, with VLAN 1 kept for the existing LAN.
2. Move the Pi 5, Pi 400, rocky-lab01, and the Proxmox laptop (port 5) onto VLAN 20, one at a time.
3. Move the PC and Mac Mini onto VLAN 30.
4. Set port 4 back to a spare port, or remove it from the VLANs.
5. Record the final state in this README.

## Status
- [x] Switch reachable and admin password changed
- [x] Management address set to `192.168.1.250`
- [x] VLANs 10, 20, 30, 40 created (port 4 tagged)
- [x] VLAN 1 confirmed unchanged, internet and LAN verified
- [ ] Port 8 trunk to OPNsense (waiting on the M93p)
- [ ] Devices moved onto VLANs

## Related
- Lab 22, WireGuard VPN and segmentation: the remote-access path to the LAN
- Lab 27, Wazuh SIEM and failed-login analysis (on hold)

