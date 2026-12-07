# Example 1: Baseline Lab Reproduction
# Mirrors the upstream Google Cloud "Change Firewall Rules using Terraform and Cloud Shell"
# exercise: test-network-<suffix> + test-firewall-<suffix> allowing ICMP and TCP 80, 8080, 1000-2000
# from VMs tagged "web".

variable "project_id" {
  description = "Sandbox Google Cloud Project ID."
  type        = string
}

module "baseline_firewall_lab" {
  source = "../.."

  project_id              = var.project_id
  name_suffix             = "lab-basic"
  auto_create_subnetworks = true
  source_tags             = ["web"]
  target_tags             = []
  enable_firewall_logging = false

  allow_rules = [
    {
      protocol = "icmp"
    },
    {
      protocol = "tcp"
      ports    = ["80", "8080", "1000-2000"]
    }
  ]
}

output "firewall_name" {
  value = module.baseline_firewall_lab.firewall_name
}

output "gcloud_verify_command" {
  value = module.baseline_firewall_lab.gcloud_verify_command
}
