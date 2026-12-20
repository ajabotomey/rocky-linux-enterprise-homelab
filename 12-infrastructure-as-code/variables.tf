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

variable "ci_user" {
  description = "Login user created by cloud-init"
  type        = string
  default     = "aj"
}

variable "ci_ssh_pubkey_file" {
  description = "Path to the SSH public key for ci_user. Use an absolute path; Terraform does not expand ~."
  type        = string
}
