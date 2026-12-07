variable "project_id" {
  description = "Google Cloud Project ID."
  type        = string
}

variable "network_name" {
  description = "Name of the VPC network."
  type        = string
}

variable "auto_create_subnetworks" {
  description = "Whether to automatically create a subnet in each region (false = custom-mode VPC)."
  type        = bool
  default     = false
}

variable "routing_mode" {
  description = "Network-wide routing mode (REGIONAL or GLOBAL)."
  type        = string
  default     = "REGIONAL"
}
