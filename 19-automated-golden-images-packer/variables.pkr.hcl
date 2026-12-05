variable "proxmox_api_url" {
  type        = string
  description = "Proxmox VE API URL (e.g., https://192.168.1.x:8006/api2/json)"
}

variable "proxmox_api_token_id" {
  type        = string
  description = "Proxmox API Token ID (e.g., tofu@pve!iac)"
}

variable "proxmox_api_token_secret" {
  type        = string
  sensitive   = true
  description = "Proxmox API Token Secret"
}

variable "proxmox_node" {
  type    = string
  default = "proxmox"
}

variable "proxmox_storage_pool" {
  type    = string
  default = "local-lvm"
}

variable "iso_file" {
  type    = string
  default = "local:iso/Rocky-10.3-x86_64-dvd1.iso"
}
