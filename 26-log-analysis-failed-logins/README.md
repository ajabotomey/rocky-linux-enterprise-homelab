# Lab 26: Install a Free SIEM (Wazuh) and Analyse Failed Logins

## Scenario & Objective
Lab 13 ships logs to Loki, but nothing in the lab watches them for security events. This lab installs a free, open-source SIEM (Wazuh), connects the Rocky Linux nodes to it as agents, and uses it to find failed logins and raise an alert. It is a learning lab: the goal is to understand how a SIEM collects, detects and alerts.

Based on the "Build a Log Analysis Lab" step of [Cyber With Sandra's home lab series](https://www.instagram.com/p/DgQ-9YGFkh8/?img_index=5) (lab 4 of 5). Wazuh is the free, full-featured option from that list. Splunk Free is also possible, but it has a daily ingest cap and a smaller free detection set.

## Architecture
* **Wazuh all-in-one server** on a new VM, `rocky-siem01`, on Proxmox. It runs the manager, the indexer and the dashboard. Keeping it off `rocky-lab01` avoids competing with Loki and Grafana for memory.
* **Wazuh agents** on `rocky-lab01`, `rocky-nfs01` and `rocky-idm01`. Each agent sends events to the manager on TCP 1514 and enrolls on TCP 1515.
* **Dashboard** on HTTPS 443, reached from the LAN only.

The Raspberry Pis are out of scope. They are already covered by Uptime Kuma and key-only SSH.

## Prerequisites
* VM sizing: at least 4 vCPU, 8 GB RAM and 50 GB disk. The indexer is memory-hungry, so check the Proxmox host has the headroom before creating the VM.
* Rocky Linux 9 on the VM, with a static address or DHCP reservation that the agents can reach.
* Snapshot the VM before installing so it can be rolled back.

## Steps
1. **Create the VM and confirm access.** Give it a fixed address and check SSH from the LAN or over WireGuard.
2. **Install Wazuh all-in-one.** Follow the current Wazuh quickstart for Rocky Linux and run its all-in-one installer. The installer prints the dashboard admin password once. Store it in the password manager, not in this repo.
3. **Check the services.** `systemctl status wazuh-manager wazuh-indexer wazuh-dashboard` should show all three active.
4. **Open the firewall** on `rocky-siem01` for 1514/tcp, 1515/tcp and 443/tcp, from the LAN only.
5. **Install the agent on `rocky-lab01`** from the Wazuh repo, pointing it at `rocky-siem01`. Start `wazuh-agent` and confirm it shows as Active in the dashboard.
6. **Repeat on `rocky-nfs01` and `rocky-idm01`.** Each node should appear as its own agent.
7. **Find the failed logins.** In the dashboard, open Security events and filter on the authentication-failed rule group. Confirm sshd failures appear for each agent. Note the rule IDs and descriptions you see, rather than relying on a list written here.
8. **Create one alert.** First, check that Wazuh's built-in brute-force rule fires after repeated failures. Then write a custom rule that fires on 5 failed SSH logins from one source within 2 minutes, to learn the rule syntax. Test it by failing SSH logins on purpose against `rocky-lab01` from the PC.
9. **Build a small dashboard.** A chart of failed logins by agent over time is enough.

## Verification
Record in `verification-output.txt`:
* `systemctl status` output for the three Wazuh services.
* The agent list showing all three Rocky nodes as Active.
* A screenshot of the failed-login chart (`screenshots/`).
* The alert firing after the deliberate failed logins.

## Notes and Limits
* `rocky-lab01` will send the same journal data to both Wazuh and Promtail. Duplicate collection is fine for learning, but it is not a production design.
* Only test failed logins against hosts and accounts you own.
* The dashboard password and agent registration details stay out of the repo.

## Status
On hold. There is not enough memory on the Proxmox host for the SIEM VM without shutting down the Windows Server VM, `rocky-nfs01` or `rocky-idm01`, and there are no spare Pis. The Pi 5 is ruled out as a SIEM host because it runs the public proxy and the password manager.

To restart: free about 8 GB RAM on Proxmox, or find a spare machine with 8 GB RAM and fast storage, then start at step 1.

