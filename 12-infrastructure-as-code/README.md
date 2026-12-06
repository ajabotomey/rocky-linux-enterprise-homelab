# Lab 12: Infrastructure as Code with OpenTofu & Proxmox VE

## Scenario & Objective
Provisioning virtual machines manually through a web UI does not scale and leaves no auditable history of changes. In this lab I wrote declarative **OpenTofu** configuration with the `bpg/proxmox` provider to:

1. Build a cloud-init-ready Rocky Linux template (`9201`) from my golden template (`9000`).
2. Provision a linked-clone VM (`9200` / `rocky-iac-test`) from `9201`, with a login user and SSH key injected by cloud-init.
3. Verify the result in OpenTofu state, in the Proxmox VE UI, and over SSH.
4. Tear the VM down with `tofu destroy`, keeping API credentials and local config out of version control.

## Architecture & Security Controls
* **IaC engine:** OpenTofu (`>= 1.6.0`) with the `bpg/proxmox` provider pinned to `~> 0.69`, lock file committed (`.terraform.lock.hcl`)
* **API secret:** Proxmox API token (`tofu@pve!iac`) marked `sensitive = true` in `variables.tf` and supplied at runtime through the `TF_VAR_pve_api_token` environment variable. It is never written to a file.
* **Local config:** `terraform.tfvars` and state files are excluded by `.gitignore`, along with the plan files (`tfplan`, `destroy.tfplan`).
* **Cloud-init:** a login user (`ci_user`, default `aj`) with an SSH public key read from a local file (`ci_ssh_pubkey_file`). Only the file path is in the configuration, not the key. The IP address comes from DHCP.
* **Guest agent:** `qemu-guest-agent` enabled on the VM.

## Provisioned Resources

| Resource | Purpose |
|---|---|
| Template `9201` (`rocky-template-cloudinit`) | Cloud-init 24.4 installed and identity cleared, then converted to a template. Built by hand from a clone of `9000`, not by OpenTofu. |
| `proxmox_virtual_environment_vm.rocky_iac_test` | VM `9200` (`rocky-iac-test`), a linked clone of `9201`, created stopped (`started = false`), with an `initialization` block. |

## Implementation Summary
1. **Declarative configuration:** [`variables.tf`](./variables.tf) and [`main.tf`](./main.tf) define the provider, the cloud-init variables, and the linked-clone VM with its `initialization` block.
2. **Build the cloud-init template:** cloned `9000`, installed `cloud-init`, cleared the SSH host keys so they regenerate on first boot, shut down, and converted the clone to template `9201`.
3. **Plan & apply:** `tofu plan -out=tfplan` followed by `tofu apply tfplan`. The plan showed the clone from `9201` and the cloud-init `initialization` block. A plan made before a configuration change is stale and must be regenerated.
4. **Verify:** logged in over SSH as `aj` with the key. `cloud-init status --long` reported `status: done` and the hostname `rocky-iac-test`. Checked the VM in Proxmox and with `qm agent` and `qm config`.
5. **Destroy:** `tofu plan -destroy -out=destroy.tfplan` followed by `tofu apply destroy.tfplan`. Template `9000` and template `9201` were kept. `9000` cannot be deleted while a linked clone of it exists.

## Proof of Work
**Cloud-init run (current):**
* [`cloud-init-verification-output.txt`](./cloud-init-verification-output.txt): template preparation (`9000` → `9201`), VM lifecycle (`9201` → `9200`), and destroy
* [`plan-output.txt`](./plan-output.txt): plan with `clone vm_id = 9201` and the `initialization` block
* [`destroy-plan-output.txt`](./destroy-plan-output.txt) and [`destroy-apply-output.txt`](./destroy-apply-output.txt): destroy of `9200`

**Earlier linked-clone run (without cloud-init):**
* [`apply-output.txt`](./apply-output.txt): apply log
* [`verification-output.txt`](./verification-output.txt): state and Proxmox verification
* [`destroy-output.txt`](./destroy-output.txt): destroy log

## Issues Encountered
* **No cloud-init on the template:** `9000` did not have `cloud-init` installed (`rpm -q cloud-init` returned "not installed"). Fixed by building `9201` from a clone.
* **Guest exec blocked:** `qm guest exec` returns "Command guest-exec has been disabled". I did not work around it. The package was checked from the VM console instead.
* **Host keys regenerated on boot:** I expected the clone to have no SSH host keys, but they were regenerated at first boot. Removed them before making the template, so each VM gets fresh keys.
* **Provider deprecation warnings:** the provider warns about the `user` string field. Cloud-init reports `degraded done` because of this. The status is `done`, so the run succeeded.
* **Stale plan file:** a `tfplan` created before a configuration change caused a plan error. Regenerate the plan file after every change.
* **Template dependency:** a template with linked clones cannot be removed. This is why `9000` is still in place.

## Lessons Learned
* Proxmox does not let you change a template in place. Make the change in a clone, then convert that clone to a template with a new ID.
* Terraform does not remember its plan. Each apply must use a plan made from the current configuration.
