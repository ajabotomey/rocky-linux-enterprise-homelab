terraform {
  required_version = ">= 1.6.0"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.69"
    }
  }
}

provider "proxmox" {
  endpoint  = var.pve_endpoint
  api_token = var.pve_api_token
  insecure  = true
}

resource "proxmox_virtual_environment_vm" "rocky_iac_test" {
  name      = var.target_vm_name
  node_name = var.pve_node_name
  vm_id     = var.target_vm_id
  started   = false

  clone {
    vm_id = var.template_vm_id
    full  = false
  }

  agent {
    enabled = true
  }

  initialization {
    user_account {
      username = var.ci_user
      keys     = [trimspace(file(var.ci_ssh_pubkey_file))]
    }

    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }
  }
}
