# Lab 26: iPad Wall Monitor

## Scenario & Objective
An old iPad 5th gen (A9, 2 GB RAM, iPadOS 16.7, Safari 16) is mounted as a status wall for the whole homelab. It shows one banner (green, amber or red), a card per host (CPU, RAM, disk, uptime, a one-hour CPU sparkline) and a list of what needs attention. Uptime Kuma alone was rejected: it only knows if a service answers, not how a host is doing.

## Architecture
```
iPad (Safari 16) --HTTP:8080--> Pi 400 nginx (Quadlet, host network)
                                  |-- /prom/api/v1/query*  -> 192.168.1.166:9091 (Prometheus)
                                  |-- /am/api/v2/alerts    -> 192.168.1.166:9093 (Alertmanager)
                                  `-- /kuma/metrics        -> 127.0.0.1:3001  (Kuma; key added by nginx)
```
| Part | Where | Notes |
|------|-------|-------|
| `index.html`, `monitor.js` | Pi 400 `~/wall-monitor/` | Plain JS, no framework. Polls every 15 s. Decision logic is in `monitor.js` and tested under node (`monitor.test.js`). |
| `nginx.conf.template` | Pi 400 | Allowlist: only the three paths above plus `/`; everything else is 404. The Kuma key is injected from `/etc/wall-monitor.env` and never reaches the iPad. |
| `wall-monitor.container` | Pi 400 | Rootless Quadlet, `nginx:stable`, read-only mounts. |
| `alertmanager.yml` | `rocky-lab01` | Adds a Telegram receiver (phone alerts only; the iPad has no sound). |
| `deploy-wall-monitor.yml` | Ansible | Deploys the page on each push to Gitea; a manual run also updates Alertmanager and rolls it back on failure. |

The page runs on the Pi 400, not on the machines it monitors, so it keeps working when `rocky-lab01` is down.

### Banner rules
| Banner | When |
|--------|------|
| Red | Prometheus or Alertmanager data is older than 60 s, or has never loaded |
| Amber | No hosts reported, any alert firing, a host down, a Kuma monitor down, Kuma reporting no monitors, or Kuma unreachable (401, timeout, older than 60 s) |
| Green | None of the above |

An empty `up` result is never green. A host with `up == 0` shows DOWN, not "0 %". Only node_exporter targets (`:9100`) become host cards.

### What Kuma still does
Kuma still runs the HTTP and TCP checks for individual services. The page reads its `/metrics`, shows every monitor as a chip and lists the ones that are down. Chips are hidden when that data is older than 60 s.

### Disk tiles
The page queries `sum by (device) (smartctl_device_attribute{attribute_value_type="raw", attribute_name=~"Current_Pending_Sector|Reported_Uncorrect|Reallocated_Sector_Ct"})` through the `/prom/` proxy and draws one tile per disk. Source is `smartctl_exporter` on the Proxmox host (`192.168.1.50:9633`, Prometheus job `proxmox_smart`).
- Tile is red with the count when the sum is above 0. Otherwise it reads "No bad sectors".
- Overall SMART status is not used for the tile: `sda` reported PASSED while its attribute counts were non-zero.
- The matching alert rules are in `27-disk-health-scrutiny/configs/disk-alert-rules.yml`. Once loaded on `rocky-lab01`, they go through Alertmanager, so they also drive the banner and the Telegram alert.
- Tiles do not change the banner rules above.

### Security
- The iPad's address, `192.168.1.97`, is set manually on the iPad (the Starlink router has no DHCP reservation). If it changes, the rule goes stale.
- Plain HTTP on the LAN. `ufw` on the Pi 400 admits port 8080 only from the iPad.
- Kuma key: `/etc/wall-monitor.env` on the Pi 400, owned by `aj`, mode 600 (a rootless Quadlet reads it as `aj`, so root-only would break it; any process running as `aj` can read it).
```bash
sudo ufw allow from 192.168.1.97 to any port 8080 proto tcp
sudo ufw status | grep 8080
```

### After OPNsense (VLAN rules)
| From | To | Port |
|------|----|------|
| iPad | Pi 400 | 8080/tcp |
| Pi 400 | `rocky-lab01` | 9091/tcp, 9093/tcp |

## Implementation Summary
### Adding a host
The page draws a card for every `up{instance=~".*:9100"}` target, named by its `node` label (`14-incident-alerting-alertmanager/configs/prometheus.yml`). `InstanceDown` alerts apply to each one. To add Proxmox (`.50`), the Pi 5 (`.75`) and the Pi 400 (`.209`):

1. On Proxmox, the Pi 5 and the Pi 400: `sudo apt install prometheus-node-exporter` (no `sudo` as root on Proxmox).
2. Where `ufw` is on: `sudo ufw allow from 192.168.1.166 to any port 9100 proto tcp`. The port is unauthenticated, so open it to `rocky-lab01` only.
3. From `rocky-lab01`, each of these must print `200`:
   ```bash
   for ip in 50 75 209; do curl -s -m 5 -o /dev/null -w "$ip %{http_code}\n" http://192.168.1.$ip:9100/metrics; done
   ```
4. On `rocky-lab01`, compare the live `prometheus.yml` with the repo copy, apply the new targets, then `systemctl --user restart prometheus`.
5. Redeploy the page: `ansible-playbook -i 07-ansible-automation/inventory.ini 26-ipad-wall-monitor/deploy-wall-monitor.yml --limit pi400`.

### iPad setup
1. Settings, Display & Brightness, Auto-Lock: **Never**. Safari pauses page timers when the iPad locks, and a sleeping wall monitor can't turn red.
2. Open the page, then Settings, Accessibility, Guided Access: on, so a touch can't leave the page.
3. Leave the iPad on power.

### CI/CD
`.gitea/workflows/infra-validation.yml` runs on every push to Gitea's `main`. It runs the page test (`monitor.test.js`), checks the nginx and Alertmanager configs and syntax-checks the playbooks, along with the repo's OpenTofu and Kubernetes checks.

If those pass, `deploy-wall-monitor` copies the page to the Pi 400, restarts `wall-monitor` when a file changed, and fails if the Pi serves anything other than the new `index.html` and `monitor.js`. Alertmanager is only updated by a manual run with `deploy` set to `true`.

| Gitea secret | Used for |
|--------------|----------|
| `DEPLOY_SSH_KEY` | Private key for deploys. Its public half is in `~/.ssh/authorized_keys` on the Pi 400, limited with `from="192.168.1.166"`. A manual run also needs it on `rocky-lab01`. |
| `TELEGRAM_CHAT_ID` | Manual runs only, for the Alertmanager config. |

Anyone who can push to Gitea's `main` can change what runs on the Pi 400.

`./push-all.sh` (`.\push-all` on Windows) pushes `main` to Gitea and GitHub. A change merged on GitHub deploys only once it has been pushed to Gitea.

### Telegram
`alertmanager.yml` has a Telegram receiver, validated by `amtool check-config` in CI. A real test alert (`Lab26Test`, posted to Alertmanager's API) reached the phone on 2026-12-20. The bot is the one Uptime Kuma already uses: the token and chat ID were copied from Kuma's database to the host over ssh, never shown or typed. The token belongs in `~/observability/alertmanager/config/telegram_token` on `rocky-lab01` (mode 600, read by `bot_token_file`). The committed `chat_id` is the placeholder `1`; the real one lives on the host and in the Gitea secret `TELEGRAM_CHAT_ID`. Never commit either.

## Problems Hit and Fixes
- nginx `alias` on `location = /` makes the index module look for `index.htmlindex.html` and return 500. Use `root` plus `try_files`. nginx logs it at `[alert]`, so `grep -i error` misses it.
- `amtool` rejects `chat_id: 0` as missing; the placeholder is `1`.
- The page found real failures on day one: `tuned` timed out at boot on two hosts, and the FreeIPA CA (`pki-tomcatd`) was down on `rocky-idm01`.

### Deploy log
- **2026-12-25:** Pi 400 wall page restored to `origin/main` `d7ac7ff` (service chips and short host names from `86dcb27`), plus the disk tiles from branch `lab-26-disk-health-tile`. `index.html` was copied with `scp` and `wall-monitor` restarted with `systemctl --user restart wall-monitor`. The iPad showed 11 of 11 services and both disk tiles afterwards. Ansible was not used.
- Verify a copy on the Pi with `md5sum ~/wall-monitor/*` and compare it with the repo copies. The Pi's `monitor.js` and `nginx.conf.template` were not checked, so do that before the next change.
- The disk tiles have since been merged into `main`, so the automatic deploy includes them.

## Proof of Work
* [`configs/index.html`](./configs/index.html): the page
* [`configs/monitor.js`](./configs/monitor.js): the banner and parsing logic
* [`configs/monitor.test.js`](./configs/monitor.test.js): its test, run by CI
* [`configs/nginx.conf.template`](./configs/nginx.conf.template): the proxy allowlist
* [`configs/wall-monitor.container`](./configs/wall-monitor.container): the Quadlet
* [`configs/alertmanager.yml`](./configs/alertmanager.yml): the Telegram receiver, with a placeholder chat ID
* [`deploy-wall-monitor.yml`](./deploy-wall-monitor.yml): the deploy playbook
* [`.gitea/workflows/infra-validation.yml`](../.gitea/workflows/infra-validation.yml): checks and deploy job
* [`verification-output.txt`](./verification-output.txt): allowlist, failure drills, Telegram test and deploy dry run

## Follow-Ups
* **Off-host alerting.** Alertmanager runs on `rocky-lab01`. If that host dies, no Telegram alert is sent. The iPad shows red within 60 s, but nobody is looking at it. Off-host alerting (Lab 23's Pi) would close this.
* Check the Telegram "resolved" message.
* Run the Alertmanager stall drill.
* Run the manual (`deploy` = `true`) job once.
