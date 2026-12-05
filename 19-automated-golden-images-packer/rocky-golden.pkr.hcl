packer {
  required_plugins {
    proxmox = {
      version = ">= 1.1.8"
      source  = "github.com/hashicorp/proxmox"
    }
  }
}

source "proxmox-iso" "rocky10" {
  proxmox_url              = var.proxmox_api_url
  username                 = var.proxmox_api_token_id
  token                    = var.proxmox_api_token_secret
  insecure_skip_tls_verify = true

  node                 = var.proxmox_node
  vm_id                = 9101
  vm_name              = "rocky-10-packer-template"
  template_description = "Automated Rocky Linux 10.3 Golden Image built via Packer & Kickstart"

  boot_iso {
    type     = "scsi"
    iso_file = var.iso_file
    unmount  = true
  }

  qemu_agent = true
  cores      = 2
  memory     = 2048
  cpu_type   = "host"
  scsi_controller = "virtio-scsi-single"

  disks {
    disk_size    = "20G"
    storage_pool = var.proxmox_storage_pool
    type         = "virtio"
  }

  network_adapters {
    model  = "virtio"
    bridge = "vmbr0"
  }

  http_directory = "http"
  http_port_min  = 8802
  http_port_max  = 8802

  boot_wait = "10s"
  boot_command = [
    "e<wait>",
    "<down><down><end>",
    " inst.text inst.ks=http://{{ .HTTPIP }}:{{ .HTTPPort }}/ks.cfg",
    "<f10>"
  ]

  ssh_username           = "aj"
  ssh_password           = "PackerTempPass123!"
  ssh_timeout            = "20m"
  ssh_pty                = true
}

build {
  sources = ["source.proxmox-iso.rocky10"]

  provisioner "shell" {
    inline = [
      "echo '=== Hardening & Cleaning Golden Image ==='",
      "sudo dnf update -y",
      "sudo cloud-init clean --logs",
      "sudo truncate -s 0 /etc/machine-id",
      "sudo rm -f /var/lib/dbus/machine-id",
      "sudo rm -f /etc/ssh/ssh_host_*",
      "sudo rm -rf /tmp/* /var/tmp/*",
      "history -c"
    ]
  }
}
