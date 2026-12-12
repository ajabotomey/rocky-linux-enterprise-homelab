# Lab 24: Self-Hosted Vaultwarden behind Nginx Proxy Manager on a Raspberry Pi 5

## Scenario & Objective
A password manager should not depend on a third-party cloud. In this lab I ran **Vaultwarden** (a Bitwarden-compatible server) on a Raspberry Pi 5 and made it reachable at `https://vaultwarden.ajhomelab.com` from home and over the Lab 22 WireGuard VPN. It is not exposed to the internet.

1. Run Vaultwarden as a rootless Podman Quadlet on the Pi 5 (Debian 13 trixie).
2. Put it behind **Nginx Proxy Manager (NPM)** so TLS terminates in one place, and other services can share the same proxy later.
3. Issue one **wildcard certificate** for `*.ajhomelab.com` and `ajhomelab.com` with Let's Encrypt, using a Cloudflare DNS-01 challenge, so no port has to be open to the internet.
4. Lock the server down: signups off, two-step login on, image pinned, nightly backups, and an uptime check from the off-host Pi 400 (Lab 23).

## Architecture
* **Host:** Raspberry Pi 5, Debian 13, Podman installed, lingering enabled so rootless containers start at boot without a login. Wired `eth0` at `192.168.1.75`.
* **Vaultwarden:** `docker.io/vaultwarden/server:1.37.5`, data in the named volume `vaultwarden-data`, on the `proxy` Podman network. No host port is published, so only NPM can reach it.
* **Nginx Proxy Manager:** `docker.io/jc21/nginx-proxy-manager:latest`, publishing `80` and `443` to the LAN, and the admin UI on `127.0.0.1:81` only. The admin UI is served over HTTPS at `https://npm.ajhomelab.com`, through an NPM proxy host that forwards to `http://npm:81`. Data lives in the volumes `npm-data` and `npm-letsencrypt`.
* **Host firewall:** `ufw` is active with default deny incoming. Only `22`, `80` and `443` are open, and only from `192.168.1.0/24`. Port `81` is not open to the LAN.
* **SSH:** `PermitRootLogin no` and `PasswordAuthentication no`, set in `/etc/ssh/sshd_config.d/10-hardening.conf`.
* **TLS:** one certificate for `*.ajhomelab.com` and `ajhomelab.com`, issued through Cloudflare DNS-01. The Cloudflare token is scoped to the `ajhomelab.com` zone with DNS Edit and Zone Read only, and lives in `/etc/letsencrypt/cloudflare.ini` with mode `600`.
* **DNS:** `vaultwarden.ajhomelab.com` is an A record to `192.168.1.75`, set to DNS only (not proxied), so clients on the LAN and the VPN resolve to the Pi directly.
* **Access:** home Wi-Fi, or the Lab 22 WireGuard tunnel routing `192.168.1.0/24`. No router port forwarding.

## Implementation Summary
1. **Rootless ports below 1024:** Rootless Podman can't bind `80` or `443` by default, so `net.ipv4.ip_unprivileged_port_start=80` was set in `/etc/sysctl.d/99-unpriv-ports.conf`.
2. **Shared network:** `proxy.network` creates a `proxy` network that NPM and Vaultwarden both join, so NPM reaches Vaultwarden by container name.
3. **Vaultwarden Quadlet:** `vaultwarden.container` with `DOMAIN=https://vaultwarden.ajhomelab.com`. Signups were first left on to create the account, then set to `false`.
4. **NPM Quadlet:** `npm.container` publishes `80`, `443`, and `127.0.0.1:81`.
5. **Certificate:** a Cloudflare API token was created, scoped as above, and saved to `/etc/letsencrypt/cloudflare.ini`. NPM requested a DNS-01 certificate. The first request covered only `*.ajhomelab.com`, so a second certificate was issued with `ajhomelab.com` added, because NPM can't add names to an existing certificate.
6. **Proxy host:** `vaultwarden.ajhomelab.com` forwards to `http://vaultwarden:80`, with Force SSL and HTTP/2 on, and Block Common Exploits on.
7. **Backups:** [`configs/vaultwarden-backup.sh`](./configs/vaultwarden-backup.sh) stops Vaultwarden, exports `vaultwarden-data` to `~/backups/vaultwarden/`, keeps the newest seven tars, and restarts it through an `EXIT` trap. [`configs/vaultwarden-backup.timer`](./configs/vaultwarden-backup.timer) runs it daily at 03:30, after the Kuma backup at 03:00.
8. **Monitoring:** an HTTPS monitor for `https://vaultwarden.ajhomelab.com` runs on the Pi 400's Uptime Kuma, so an outage on the Pi 5 sends a Telegram alert from outside the Pi 5.
9. **HTTPS admin route:** a proxy host for `npm.ajhomelab.com` forwards to `http://npm:81` on the `proxy` network, with the wildcard certificate, Force SSL and HTTP/2. Once it worked, `npm.container` was changed back to `PublishPort=127.0.0.1:81:81`, and the LAN `ufw` rule for port `81` was deleted. The Homepage NPM card now links to `https://npm.ajhomelab.com`.
10. **Host firewall and SSH:** `ufw` was enabled with default deny incoming, and SSH and HTTP/HTTPS were opened from `192.168.1.0/24`. `PasswordAuthentication no` and `PermitRootLogin no` went in `/etc/ssh/sshd_config.d/10-hardening.conf`, checked with `sshd -t` before the reload. These steps are also in [`../07-ansible-automation/pi-rebuild.yml`](../07-ansible-automation/pi-rebuild.yml).

**Timer time zone:** the Pi 5 reports its timer in GMT, so `03:30` on this host is 03:30 GMT. The Pi 400 in Lab 23 is on AEST, so its `03:00` is a different wall-clock time. Check each host's zone before relying on the schedule.

## Problems Hit and Fixes
* **Quadlet can't be enabled.** `systemctl --user enable vaultwarden` failed with "transient or generated". Quadlet units are started with `systemctl --user start` after `daemon-reload`, and `[Install] WantedBy=default.target` handles boot.
* **NPM restart loop.** A host `nginx` package was holding port 80, so NPM kept restarting (restart counter reached 10). Fix: stop and disable nginx, and remove its site files. Ports `80`, `443` and `81` now belong to NPM's `rootlessport` process.
* **DNS pointed at the wrong address.** The name first resolved to `172.25.183.201`, a private address that isn't on the lab. The WireGuard tunnel couldn't reach it, so the browser timed out. Fix: set the A record to `192.168.1.75`, DNS only, and clear the client's DNS cache.
* **Admin UI reachable over plain HTTP.** To reach the NPM admin from the PC, `npm.container` published `81:81` on every interface, so the admin login travelled over unencrypted HTTP on the LAN. Fix: serve the admin UI through its own HTTPS proxy host, then bind `127.0.0.1:81` again and remove the LAN `ufw` rule. Use an SSH tunnel for emergencies: `ssh -L 8081:127.0.0.1:81 aj@192.168.1.75`.
* **Cloudflare steps didn't match the screen.** The dashboard layout had changed from the guide. The token was built from the permissions the screen actually offered, and the final summary showed DNS Edit, DNS Read and Zone Read for `ajhomelab.com`.
* **Antivirus HTTPS scanning on the PC.** Avast re-signs HTTPS on the PC, so the certificate it sees has an Avast issuer rather than Let's Encrypt. Phones and other devices see the real certificate. An Avast web-shield exception for `vaultwarden.ajhomelab.com` would let the PC see it too; this has not been set up yet.

## Proof of Work
* [`configs/vaultwarden-backup.sh`](./configs/vaultwarden-backup.sh), [`configs/vaultwarden-backup.service`](./configs/vaultwarden-backup.service), [`configs/vaultwarden-backup.timer`](./configs/vaultwarden-backup.timer): the nightly export with seven-copy retention
* [`configs/vaultwarden.container`](./configs/vaultwarden.container): the Vaultwarden Quadlet, pinned to 1.37.5, signups off
* [`configs/npm.container`](./configs/npm.container): the NPM Quadlet, publishing 80 and 443 and the admin UI on localhost only
* [`../07-ansible-automation/pi-rebuild.yml`](../07-ansible-automation/pi-rebuild.yml) and [`../07-ansible-automation/pi-restore.yml`](../07-ansible-automation/pi-restore.yml): rebuild the Pi from this repo, then restore the Vaultwarden volume from the newest off-site backup
* [`configs/proxy.network`](./configs/proxy.network): the shared Podman network
* [`verification-output.txt`](./verification-output.txt): service states, listening ports, the backup timer, and the wildcard certificate served on the LAN address

## Follow-Ups
* Off-site copy: `pi-offsite-sync@vaultwarden.timer` (04:30) encrypts the newest backup with `age` and copies it to the Oracle VM. The playbook installs it. Confirm that its runs succeed, since the first result has not been checked yet.
* Add a restore test for the Vaultwarden backup, the same as the Kuma restore test in Lab 23.
* Move Lab 23's Kuma backups and Lab 24's Vaultwarden backups to one off-host location.
* Add more services behind NPM as the Pi takes on more roles.
