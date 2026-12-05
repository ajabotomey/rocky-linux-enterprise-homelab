# Lab 21: Secrets Management with OpenBao

## Scenario & Objective
Hardcoding database credentials, API keys, and tokens in configuration files or `.env` files creates high-risk credential sprawl. In this lab, I deployed **OpenBao** (the open-source, Linux Foundation-backed fork of HashiCorp Vault) as a rootless Podman Quadlet on `rocky-lab01`, initialized and unsealed an encrypted **Raft** storage backend, enabled a **KV v2** secrets engine, and enforced least-privilege access via HCL policies and scoped tokens.

## Secrets Management Architecture
* **Rootless OpenBao Server ([`configs/openbao.container`](./configs/openbao.container), [`configs/openbao.hcl`](./configs/openbao.hcl)):** Runs `quay.io/openbao/openbao:latest` with a `128M` memory cap, Raft integrated storage (`/openbao/file`), SELinux `:Z` volume mounts, and TCP API access on `8200/tcp`.
* **KV v2 Secrets & Policy-Based Access Control ([`configs/homelab-reader.hcl`](./configs/homelab-reader.hcl)):** Stores versioned infrastructure credentials (`secret/homelab/database`, `secret/homelab/ci-runner`) and enforces least-privilege read-only access (`capabilities = ["read"]`), verified via REST API (`200` on read vs. `403 Forbidden` on write).

## Proof of Work
* **Server Config, Quadlet & HCL Policy:** [`configs/openbao.hcl`](./configs/openbao.hcl), [`configs/openbao.container`](./configs/openbao.container), [`configs/homelab-reader.hcl`](./configs/homelab-reader.hcl)
* **Seal Status, Policy & RBAC API Verification:** [`verification-output.txt`](./verification-output.txt)
