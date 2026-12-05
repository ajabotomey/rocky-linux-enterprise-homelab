# Lab 18: Internal PKI & HTTPS Reverse Proxy with FreeIPA CA & Nginx

## Scenario & Objective
Exposing internal administrative dashboards over unencrypted HTTP across raw port numbers (`:3000`, `:3030`) exposes credentials in transit and complicates operator access. In this lab, I leveraged the **FreeIPA Dogtag Certificate Authority** (`rocky-idm01`) to issue and automatically renew X.509 TLS certificates (`ipa-getcert` / `certmonger`), registered internal DNS `A` records and `HTTP/` service principals, and deployed an **Nginx** reverse proxy as a rootless Podman Quadlet on `rocky-lab01` (`8443/tcp`) to terminate HTTPS cleanly for **Grafana** and **Gitea**.

## Reverse Proxy & PKI Architecture
* **Internal DNS & Kerberos Service Principals (`rocky-idm01`):** Created FreeIPA DNS `A` records for `grafana.lab.local` and `git.lab.local` (`192.168.1.166`) alongside `HTTP/grafana.lab.local` and `HTTP/git.lab.local` service principals authorized for `rocky-lab01.lab.local`.
* **Automated X.509 Certificate Lifecycle (`certmonger`):** Requested FreeIPA-signed TLS certificates via `ipa-getcert request` in `/etc/pki/tls/{certs,private}` (`status: MONITORING` for automated renewal) and mounted them read-only with SELinux `:Z` labels into `~/reverse-proxy/certs/`.
* **Nginx TLS Termination (`reverse-proxy.container`):** Rootless Podman Quadlet (`nginx:alpine`) listening on `8443/tcp` (preserving `:80` for Apache `httpd`) with TLSv1.2/TLSv1.3 termination, forwarded headers, WebSocket upgrade support for Grafana Live, and `100M` upload limits for Gitea.

## Proof of Work
* **Nginx & Quadlet Configs:** [`configs/enterprise-tls.conf`](./configs/enterprise-tls.conf), [`configs/reverse-proxy.container`](./configs/reverse-proxy.container)
* **PKI, Certificate Chain & HTTPS Verification:** [`verification-output.txt`](./verification-output.txt)
