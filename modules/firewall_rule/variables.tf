variable "project_id" {
  description = "Google Cloud Project ID."
  type        = string
}

variable "firewall_name" {
  description = "Name of the VPC firewall rule."
  type        = string
}

variable "description" {
  description = "Description of the firewall rule."
  type        = string
  default     = ""
}

variable "network_name" {
  description = "Name or self_link of the VPC network to attach this firewall rule to."
  type        = string
}

variable "priority" {
  description = "Rule evaluation priority (0-65535; lower integer = higher priority)."
  type        = number
  default     = 1000
}

variable "allow_rules" {
  description = "List of allow blocks containing protocol and optional port list."
  type = list(object({
    protocol = string
    ports    = optional(list(string), [])
  }))
}

variable "source_tags" {
  description = "Source network tags permitted by the ingress rule."
  type        = list(string)
  default     = []
}

variable "source_ranges" {
  description = "Source IPv4 CIDR ranges permitted by the ingress rule."
  type        = list(string)
  default     = []
}

variable "target_tags" {
  description = "Target network tags scoping which VMs receive the ingress rule."
  type        = list(string)
  default     = []
}

variable "enable_logging" {
  description = "Enable Firewall Rules Logging."
  type        = bool
  default     = false
}

variable "log_metadata" {
  description = "Firewall logging metadata setting (INCLUDE_ALL_METADATA or EXCLUDE_ALL_METADATA)."
  type        = string
  default     = "INCLUDE_ALL_METADATA"
}
