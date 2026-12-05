# Lab 12: Infrastructure as Code with OpenTofu & Proxmox VE

## Scenario & Objective
Provisioning virtual machines manually through a web UI does not scale or provide an auditable history of infrastructure changes. In this lab, I authored declarative **OpenTofu** configuration files using the `bpg/proxmox` provider to provision a linked-clone Rocky Linux VM (`9200` / `rocky-iac-test`) from my golden template (`9000`), verified its configuration in OpenTofu state and Proxmox VE, and executed a clean teardown (`tofu destroy`) while keeping API credentials out of version control.

## Architecture & Security Controls
* **IaC Engine:** OpenTofu (`>= 1.6.0`) with pinned `bpg/proxmox` provider (`.terraform.lock.hcl`)
* **Secret Management:** Proxmox API token (`tofu@pve!iac`) marked `sensitive = true` in `variables.tf` and injected at runtime via the `TF_VAR_pve_api_token` environment variable; `.tfvars` and `*.tfstate*` excluded via `.gitignore`.
* **Provisioned Resource:** `proxmox_virtual_environment_vm.rocky_iac_test` (VM ID `9200` linked-cloned from template `9000` on node `proxmox` with QEMU Guest Agent enabled).

## Implementation Summary
1. **Declarative Configuration:** Authored [`variables.tf`](./variables.tf) and [`main.tf`](./main.tf) defining the Proxmox provider and linked-clone VM resource.
2. **Plan & Provision:** Validated the execution plan (`tofu plan`) and provisioned VM `9200` (`tofu apply`), capturing state attributes (`tofu state show`) and confirming creation in the Proxmox VE Web UI.
3. **Lifecycle Teardown:** Executed `tofu destroy` to cleanly remove VM `9200` while preserving `rocky-template` (`9000`).

## Proof of Work
* **Execution Plan:** [`plan-output.txt`](./plan-output.txt)
* **Apply Log:** [`apply-output.txt`](./apply-output.txt)
* **State Verification:** [`verification-output.txt`](./verification-output.txt)
* **Destroy Log:** [`destroy-output.txt`](./destroy-output.txt)
