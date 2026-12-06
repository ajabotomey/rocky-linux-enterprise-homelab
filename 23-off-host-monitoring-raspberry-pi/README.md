# Lab 23: Off-Host Monitoring with Uptime Kuma & Telegram Alerts

## Scenario & Objective
Labs 10 and 14 monitor the homelab from inside it. If `rocky-lab01` goes down, so does its Prometheus, Grafana and Alertmanager, and nothing reports the outage. In this lab I ran a monitor on a Raspberry Pi outside the Rocky Linux nodes, so it keeps watching when the lab is down, and I sent its alerts to a phone.

1. Run **Uptime Kuma** on a Raspberry Pi 400 as a rootless Podman Quadlet that survives reboots.
2. Monitor the Proxmox host, the Rocky Linux nodes and their services from that Pi.
3. Send alerts to a phone through **Telegram**, and confirm that a real outage produces a push notification.

## Architecture
* **Monitor host (`ajhomelab-node2`, Raspberry Pi 400):** Raspberry Pi OS 64-bit on Wi-Fi, with key-only SSH (`PasswordAuthentication no` in `/etc/ssh/sshd_config.d/00-keys-only.conf`). Wired Ethernet is unavailable until a switch with spare ports is added.
* **Uptime Kuma 2.x:** a rootless Podman Quadlet (`uptime-kuma.container`) using `docker.io/louislam/uptime-kuma:2`, port `3001`, data in a named volume, `Restart=always`. Lingering is enabled, so it runs without a login session.
* **Alert channel:** a Telegram bot. The bot token and chat ID are stored only in Uptime Kuma.
* **Monitors:** Proxmox web UI (HTTPS, self-signed certificate ignored), `rocky-lab01` SSH and Grafana, `rocky-nfs01` SSH and NFS (`2049`), `rocky-idm01` SSH, a Raspberry Pi 5 SSH check, and the monitor host's own dashboard.

Why a separate host: the monitor has to run on different hardware, with its own alert path, so a failure in the lab can't take it down too. A Lab 22 WireGuard client was considered and rejected, because routing the monitor's traffic through the monitored network would defeat the purpose.

## Implementation Summary
1. **Key-only SSH on the monitor host:** a passphrase-protected ed25519 key was added to `~/.ssh/authorized_keys`. Then `/etc/ssh/sshd_config.d/00-keys-only.conf` was created with `PasswordAuthentication no`, checked with `sshd -t`, applied with `systemctl reload ssh`, and confirmed with `sshd -T | grep -i passwordauthentication`.
2. **Uptime Kuma as a rootless Quadlet:** installed Podman 5.4.2, created `~/.config/containers/systemd/uptime-kuma.container`, then ran `systemctl --user daemon-reload`, `loginctl enable-linger`, and `systemctl --user is-active uptime-kuma`. Uptime Kuma 1.x was rejected as outdated before any monitors existed, and the image was switched to 2.x.
3. **Reboot test:** the host was rebooted, and Uptime Kuma came back without a login session, which confirms lingering works.
4. **Monitors:** eight were created, and each was confirmed up before alerts were configured.
5. **Telegram alerts:** a bot was created with BotFather, the chat was started by sending the bot a message, and the chat ID was read from `getUpdates`. Both values were entered in Kuma's Telegram notification, with **Default enabled** and **Apply on all existing monitors** set.
6. **Phone delivery:** Telegram delivered pushes once Android battery optimisation was set to Unrestricted for Telegram and Telegram was removed from the sleeping-app lists. The lock screen then showed alert text after Telegram's per-app lock-screen setting was set to Show always.

## Alert Path Trials
An ntfy.sh alert path was tried first. Messages were accepted by the server and appeared in the app, but a Samsung Galaxy S24+ did not show them as push notifications, even after the battery and background-data changes. Telegram was used instead, because its push delivery worked on the same phone. Public ntfy.sh routes alert text through a third party, and so does Telegram, so that trade-off applies to both.

## Lessons Learned
* **Phones block background delivery.** Samsung battery management can stop push delivery for an app that is otherwise working. Set the monitoring app to Unrestricted and take it off the sleeping lists.
* **Test both layers.** A test message from the notification settings confirms the channel works. Only a real down event confirms the monitor is watching. Check both before relying on the alerts.
* **Use the right URL scheme.** An `https://` URL to a plain-HTTP Grafana returned `wrong version number`. Match the scheme to the service.
* **Choose the channel the phone can receive.** Prefer a channel whose push delivery you have confirmed on the actual phone, before setting up all the monitors.

## Proof of Work
* [`configs/uptime-kuma.container`](./configs/uptime-kuma.container): the Quadlet running Uptime Kuma 2.x
* [`configs/00-keys-only.conf`](./configs/00-keys-only.conf): the SSH drop-in that disables password login
* [`verification-output.txt`](./verification-output.txt): effective `sshd` settings, the running service (running for 50 minutes at capture), and lingering enabled
* [`screenshots/kuma-monitor-list.png`](./screenshots/kuma-monitor-list.png): the Kuma dashboard with all eight monitors up
* [`screenshots/telegram-down-alert.png`](./screenshots/telegram-down-alert.png): a real outage on the Proxmox Web UI monitor (port changed to a closed port), the Telegram down alert, and the recovery message. Chat details are redacted.

## Follow-Ups
* Connect the monitor host's `eth0` once a switch with spare ports is added.
* Replace the Telegram bot token if it was ever pasted into a shared place.
