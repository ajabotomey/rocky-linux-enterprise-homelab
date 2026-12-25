# Lab 23: Off-Host Monitoring with Uptime Kuma & Telegram Alerts

## Scenario & Objective
Labs 10 and 14 monitor the homelab from inside it. If `rocky-lab01` goes down, so does its Prometheus, Grafana and Alertmanager, and nothing reports the outage. In this lab I ran a monitor on a Raspberry Pi outside the Rocky Linux nodes, so it keeps watching when the lab is down, and I sent its alerts to a phone.

1. Run **Uptime Kuma** on a Raspberry Pi 400 as a rootless Podman Quadlet that survives reboots.
2. Monitor the Proxmox host, the Rocky Linux nodes and their services from that Pi.
3. Send alerts to a phone through **Telegram**, and confirm that a real outage produces a push notification.

## Architecture
* **Monitor host (`ajhomelab-node2`, Raspberry Pi 400):** Raspberry Pi OS 64-bit, with key-only SSH (`PasswordAuthentication no` in `/etc/ssh/sshd_config.d/00-keys-only.conf`). Wired Ethernet (`eth0`, `192.168.1.209/24`, switch port 6) is the primary route at metric 100. Wi-Fi (`wlan0`, `192.168.1.210/24`) is the backup at metric 600. Both use gateway `192.168.1.1`.
* **Uptime Kuma 2.x:** a rootless Podman Quadlet (`uptime-kuma.container`) using `docker.io/louislam/uptime-kuma:2`, port `3001`, data in a named volume, `Restart=always`. Lingering is enabled, so it runs without a login session.
* **Access:** Kuma is served over HTTPS at `https://kuma.ajhomelab.com`, through the NPM proxy on the Pi 5. The NPM proxy host forwards to the Pi 400's wired address, `http://192.168.1.209:3001`. Port `3001` is open in `ufw` only from the Pi 5 (`192.168.1.75`), so plain HTTP is not reachable from other LAN machines, including the admin PC. Use `https://kuma.ajhomelab.com`.
* **DNS:** OPNsense (Unbound) has a Host Override for `kuma.ajhomelab.com` → `192.168.1.75`, so clients on every VLAN resolve the name. Without it, Unbound's private-address filter dropped the public record, which points to the private IP `192.168.1.75`, and the name failed on VLAN 30 clients.
* **Alert channel:** a Telegram bot. The bot token and chat ID are stored only in Uptime Kuma.
* **Monitors:** nine in total. Proxmox web UI (HTTPS, self-signed certificate ignored), `rocky-lab01` SSH and Grafana, `rocky-nfs01` SSH and NFS (`2049`), `rocky-idm01` SSH, a Raspberry Pi 5 SSH check, Vaultwarden on the Pi 5 (HTTPS, port `443`), and the monitor host's own dashboard. All nine were up after the Pi 400 move back to VLAN 1.

Why a separate host: the monitor has to run on different hardware, with its own alert path, so a failure in the lab can't take it down too. A Lab 22 WireGuard client was considered and rejected, because routing the monitor's traffic through the monitored network would defeat the purpose.

## Implementation Summary
1. **Key-only SSH on the monitor host:** a passphrase-protected ed25519 key was added to `~/.ssh/authorized_keys`. Then `/etc/ssh/sshd_config.d/00-keys-only.conf` was created with `PasswordAuthentication no`, checked with `sshd -t`, applied with `systemctl reload ssh`, and confirmed with `sshd -T | grep -i passwordauthentication`.
2. **Uptime Kuma as a rootless Quadlet:** installed Podman 5.4.2, created `~/.config/containers/systemd/uptime-kuma.container`, then ran `systemctl --user daemon-reload`, `loginctl enable-linger`, and `systemctl --user is-active uptime-kuma`. Uptime Kuma 1.x was rejected as outdated before any monitors existed, and the image was switched to 2.x.
3. **Reboot test:** the host was rebooted, and Uptime Kuma came back without a login session, which confirms lingering works.
4. **Monitors:** eight were created, and each was confirmed up before alerts were configured.
5. **Telegram alerts:** a bot was created with BotFather, the chat was started by sending the bot a message, and the chat ID was read from `getUpdates`. Both values were entered in Kuma's Telegram notification, with **Default enabled** and **Apply on all existing monitors** set.
6. **Phone delivery:** Telegram delivered pushes once Android battery optimisation was set to Unrestricted for Telegram and Telegram was removed from the sleeping-app lists. The lock screen then showed alert text after Telegram's per-app lock-screen setting was set to Show always.
7. **HTTPS and firewall:** Kuma was first reached over plain HTTP at `http://192.168.1.209:3001`. A proxy host for `kuma.ajhomelab.com` forwards to `http://192.168.1.209:3001` on the Pi 5's NPM, with Force SSL and the wildcard certificate. Kuma loads over HTTPS, and the Kuma dashboard still works. `ufw` on this Pi allows SSH from `192.168.1.0/24` and port `3001` only from `192.168.1.75`. The Homepage Kuma card links to the HTTPS address. The same rule is in [`../07-ansible-automation/pi-rebuild.yml`](../07-ansible-automation/pi-rebuild.yml).

## Backups
Kuma's state is a SQLite database inside the `uptime-kuma-data` volume, so a bad upgrade or a deleted volume would lose every monitor and the Telegram settings. A systemd user timer now exports that volume to a dated tar each day.

* **Script:** [`configs/kuma-backup.sh`](./configs/kuma-backup.sh) stops Kuma, runs `podman volume export` to `~/backups/uptime-kuma/`, keeps the newest seven tars, and restarts Kuma. An `EXIT` trap restarts it even if the export fails, so a failed backup can't leave the monitor stopped.
* **Schedule:** [`configs/kuma-backup.service`](./configs/kuma-backup.service) and [`configs/kuma-backup.timer`](./configs/kuma-backup.timer) run it daily at 03:00. `Persistent=true` runs a missed backup at the next boot.
* **Restore test:** a test tar was restored into a scratch volume (`uptime-kuma-restore`) and read with a read-only SQLite query. The database passed `PRAGMA integrity_check`, with 8 monitors and 1 notification, matching the live instance. The scratch volume was then removed. Kuma itself was not started from the restore, so the copy could not send alerts.
* **Off-Pi copy:** the tars are on the Pi's SD card, which would not survive a card failure. `pi-offsite-sync@uptime-kuma.timer` (04:30) now encrypts the newest tar with `age` and copies it to the Oracle VM under `/backups/pi/uptime-kuma/`. The playbook installs it. The earlier copies to an external drive on the admin PC were made by hand with `scp`, and that step is still manual.
* **Heartbeat:** a Kuma push monitor, `Pi off-site sync (uptime-kuma)`, expects a ping about every 26 hours. The sync script sends one only after the checksum matches. The push URL is stored in `/home/aj/backup-keys/kuma-push-uptime-kuma.url` on the Pi, not in this repo. If no ping arrives, Kuma alerts, which also catches a timer that stopped running. A failed ping only logs a message and does not fail the backup.

### Restore check (24 Dec 2026)
Uploading the off-site copy was not enough, so I restored one by hand from the Oracle VM:

* **Upload:** the Pi's sync script has to run as the `aj` user. Run as root, it fails with `Host key verification failed`, because root has no `known_hosts` entry for the Oracle VM. The timer already runs as `aj`.
* **Encryption:** the Pi encrypts to an `age` public key. Its private half is stored in Vaultwarden, not on the Pi. The Pi's `age` (v1.2.1) cannot read post-quantum keys, so the key was generated with `age-keygen -pq=false`.
* **Key change:** the old private key was lost, so the 16–23 Dec archives on the Oracle VM cannot be decrypted. They will age out under the seven-copy retention. The 24 Dec archive decrypts with the current key.
* **Restore:** [`scripts/restore_check.ps1`](./scripts/restore_check.ps1) runs on the admin PC, not the Pi, so the private key never lives on the Pi. It fetches the newest archive over `ssh`, copies it with `scp`, decrypts it with `age`, checks that `kuma.db` is in the archive, extracts it, runs `PRAGMA integrity_check` (result `ok`), deletes the working files and prints `PASS` or `FAIL`.
* **Result:** `PASS` on 24 Dec 2026 for `uptime-kuma-20261224-030012.tar.age`.

## Alert Path Trials
An ntfy.sh alert path was tried first. Messages were accepted by the server and appeared in the app, but a Samsung Galaxy S24+ did not show them as push notifications, even after the battery and background-data changes. Telegram was used instead, because its push delivery worked on the same phone. Public ntfy.sh routes alert text through a third party, and so does Telegram, so that trade-off applies to both.

## Lessons Learned
* **Phones block background delivery.** Samsung battery management can stop push delivery for an app that is otherwise working. Set the monitoring app to Unrestricted and take it off the sleeping lists.
* **Test both layers.** A test message from the notification settings confirms the channel works. Only a real down event confirms the monitor is watching. Check both before relying on the alerts.
* **Use the right URL scheme.** An `https://` URL to a plain-HTTP Grafana returned `wrong version number`. Match the scheme to the service.
* **Choose the channel the phone can receive.** Prefer a channel whose push delivery you have confirmed on the actual phone, before setting up all the monitors.
* **Check the off-site target, not just the timer.** The Oracle VM (1 GB RAM) stopped answering SSH banners on 23 Dec 2026, so the 14:38 sync timed out during the banner exchange. The VM's TCP port was open, but sshd sent no banner. A console restart did not bring sshd back (port 22 refused connections), so the instance was hard-reset with `oci compute instance action --action RESET`. After the reset, a banner test from OCI Cloud Shell returned `SSH-2.0-OpenSSH_9.9`. The likely cause was memory pressure, since the monitoring graphs showed memory spikes to about 85–90%, but this is not proven. The instance already had 2.5 GB of swap, which was unused after the restart. sshd is enabled, so it will start on reboot. OCI Run Command (`oci instance-agent command create`) stayed in `ACCEPTED` after the reset, so it was not usable as a fallback.

## Proof of Work
* [`configs/uptime-kuma.container`](./configs/uptime-kuma.container): the Quadlet running Uptime Kuma 2.x
* [`configs/00-keys-only.conf`](./configs/00-keys-only.conf): the SSH drop-in that disables password login
* [`configs/kuma-backup.sh`](./configs/kuma-backup.sh), [`configs/kuma-backup.service`](./configs/kuma-backup.service), [`configs/kuma-backup.timer`](./configs/kuma-backup.timer): the nightly export of the Kuma data volume, with seven-copy retention
* [`verification-output.txt`](./verification-output.txt): effective `sshd` settings, the running service (running for 50 minutes at capture), and lingering enabled
* [`screenshots/kuma-monitor-list.png`](./screenshots/kuma-monitor-list.png): the Kuma dashboard with all eight monitors up
* [`screenshots/telegram-down-alert.png`](./screenshots/telegram-down-alert.png): a real outage on the Proxmox Web UI monitor (port changed to a closed port), the Telegram down alert, and the recovery message. Chat details are redacted.

## Follow-Ups
* Check the 04:30 `pi-offsite-sync@uptime-kuma.timer` run on 25 Dec 2026 (Pi journal and Oracle listing). After it succeeds, delete the Pi's `age-recipient.old` and `age-recipient.lost` files.
* Run `restore_check.ps1` again after the next backup, to keep proving restores work.
* The external-drive copy on the admin PC is still done by hand.
* Install the updated `pi-offsite-sync.sh` on the Pi at `/usr/local/sbin/pi-offsite-sync.sh`, then run it once by hand as `aj` and confirm the Kuma monitor turns green. Until this is done, the Kuma monitor gets no sync pings.
* The Pi 400's addresses are static, set on the Pi because Starlink has no DHCP reservation option. The wired NetworkManager profile `netplan-eth0` uses `192.168.1.209/24` at metric 100. The Wi-Fi profile `netplan-wlan0-Killerbyte Workshop` uses `192.168.1.210/24` at metric 600. The NPM forward and the Pi 5's `ufw` allow rule depend on `192.168.1.209`. If a device ever conflicts with either address, check the Starlink client list.
* Failover was tested by unplugging the cable: the default route moved to `wlan0`, and SSH to `192.168.1.210` and outbound Kuma checks kept working. A reboot with the cable connected kept both metrics, and Uptime Kuma came back up with its monitors and history intact.
* The Pi 400 was briefly moved to VLAN 20 for an isolation test. It is back on VLAN 1 (house LAN), so it can reach the hosts it monitors. Switch port 6 is untagged in VLAN 1 with PVID 1 and removed from VLAN 20. The wired `eth0` takes the house-LAN address `192.168.1.209` and is the default route at metric 100. Wi-Fi is the backup at metric 600.
