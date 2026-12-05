variable "pve_endpoint" {
  description = "Proxmox VE API endpoint URL (e.g. https://192.168.1.x:8006)"
  type        = string
}

variable "pve_api_token" {
  description = "Proxmox VE API token in user@realm!tokenid=secret format"
  type        = string
  sensitive   = true
}

variable "pve_node_name" {
  description = "Proxmox node name hosting the template and target VM"
  type        = string
  default     = "proxmox"
}

variable "template_vm_id" {
  description = "Source golden template VM ID to clone"
  type        = number
  default     = 9000
}

variable "target_vm_id" {
  description = "VM ID for the newly provisioned VM"
  type        = number
  default     = 9200
}

variable "target_vm_name" {
  description = "Hostname/name for the newly provisioned VM"
  type        = string
  default     = "rocky-iac-test"
}
