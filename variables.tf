variable "project_id" {
  description = "Google Cloud Project ID where the VPC network and firewall rule will be deployed."
  type        = string

  validation {
    condition     = length(trimspace(var.project_id)) > 0
    error_message = "project_id must be a non-empty Google Cloud project ID."
  }
}

variable "region" {
  description = "Default Google Cloud region for provider operations."
  type        = string
  default     = "us-central1"
}

variable "enable_compute_api" {
  description = "Ensure the Compute Engine API (compute.googleapis.com) is enabled before provisioning network resources."
  type        = bool
  default     = true
}

variable "name_suffix" {
  description = "Optional explicit suffix appended to network and firewall names. Leave empty to generate a random 8-character hex suffix."
  type        = string
  default     = ""

  validation {
    condition     = var.name_suffix == "" || can(regex("^[a-z0-9-]+$", var.name_suffix))
    error_message = "name_suffix must contain only lowercase letters, digits, and hyphens."
  }
}

variable "network_name_prefix" {
  description = "Prefix for the VPC network name (mirrors lab naming: test-network-<suffix>)."
  type        = string
  default     = "test-network"
}

variable "auto_create_subnetworks" {
  description = "When false (recommended for security), creates a custom-mode VPC without automatic regional subnets. Set to true for exact upstream quickstart parity."
  type        = bool
  default     = false
}

variable "routing_mode" {
  description = "VPC dynamic routing mode (REGIONAL or GLOBAL)."
  type        = string
  default     = "REGIONAL"

  validation {
    condition     = contains(["REGIONAL", "GLOBAL"], var.routing_mode)
    error_message = "routing_mode must be either REGIONAL or GLOBAL."
  }
}

variable "firewall_name_prefix" {
  description = "Prefix for the VPC firewall rule name (mirrors lab naming: test-firewall-<suffix>)."
  type        = string
  default     = "test-firewall"
}

variable "firewall_description" {
  description = "Human-readable description attached to the VPC firewall rule."
  type        = string
  default     = "Declarative VPC ingress firewall rule managed by Terraform"
}

variable "firewall_priority" {
  description = "Firewall rule evaluation priority (0-65535; lower numbers have higher precedence)."
  type        = number
  default     = 1000

  validation {
    condition     = var.firewall_priority >= 0 && var.firewall_priority <= 65535
    error_message = "firewall_priority must be between 0 and 65535."
  }
}

variable "allow_rules" {
  description = "List of allowed protocol/port blocks. Defaults to the baseline lab policy (ICMP + TCP 80, 8080, 1000-2000)."
  type = list(object({
    protocol = string
    ports    = optional(list(string), [])
  }))
  default = [
    {
      protocol = "icmp"
    },
    {
      protocol = "tcp"
      ports    = ["80", "8080", "1000-2000"]
    }
  ]

  validation {
    condition     = length(var.allow_rules) > 0
    error_message = "allow_rules must contain at least one protocol entry."
  }
}

variable "source_tags" {
  description = "Source network tags permitted by the ingress firewall rule (effective for intra-VPC/peered traffic)."
  type        = list(string)
  default     = ["web"]
}

variable "source_ranges" {
  description = "Optional CIDR source IPv4 ranges permitted by the ingress rule (leave empty when using tag-only intra-VPC scoping)."
  type        = list(string)
  default     = []
}

variable "target_tags" {
  description = "Optional target network tags restricting which destination VMs receive the rule (empty applies to all VMs in the VPC)."
  type        = list(string)
  default     = []
}

variable "enable_firewall_logging" {
  description = "Enable Firewall Rules Logging to stream rule hits to Cloud Logging (compute.googleapis.com/firewall)."
  type        = bool
  default     = false
}

variable "firewall_log_metadata" {
  description = "Metadata detail level when Firewall Rules Logging is enabled (INCLUDE_ALL_METADATA or EXCLUDE_ALL_METADATA)."
  type        = string
  default     = "INCLUDE_ALL_METADATA"

  validation {
    condition     = contains(["INCLUDE_ALL_METADATA", "EXCLUDE_ALL_METADATA"], var.firewall_log_metadata)
    error_message = "firewall_log_metadata must be INCLUDE_ALL_METADATA or EXCLUDE_ALL_METADATA."
  }
}
