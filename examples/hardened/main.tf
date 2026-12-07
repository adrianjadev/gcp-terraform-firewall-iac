# Example 2: Declarative Security Hardening ("Change Firewall Rules")
# Demonstrates least-privilege VPC firewall evolution via Terraform:
# - Custom-mode VPC (no accidental auto-created subnets across all regions)
# - Narrowed protocol/port surface (TCP/443 only; removes plaintext 80/8080 & wide 1000-2000 range)
# - Explicit target_tags micro-segmentation (only VMs tagged "app-tier" accept traffic from "web")
# - Firewall Rules Logging enabled with INCLUDE_ALL_METADATA for auditability

variable "project_id" {
  description = "Sandbox Google Cloud Project ID."
  type        = string
}

module "hardened_firewall_policy" {
  source = "../.."

  project_id              = var.project_id
  name_suffix             = "hardened"
  auto_create_subnetworks = false
  firewall_description    = "Least-privilege TLS-only ingress from web tier to app-tier with audit logging"
  firewall_priority       = 900
  source_tags             = ["web"]
  target_tags             = ["app-tier"]
  enable_firewall_logging = true
  firewall_log_metadata   = "INCLUDE_ALL_METADATA"

  allow_rules = [
    {
      protocol = "tcp"
      ports    = ["443"]
    }
  ]
}

output "firewall_name" {
  value = module.hardened_firewall_policy.firewall_name
}

output "logs_explorer_firewall_query" {
  value = module.hardened_firewall_policy.logs_explorer_firewall_query
}
