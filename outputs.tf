output "network_name" {
  description = "Name of the provisioned Google Cloud VPC network."
  value       = module.vpc_network.network_name
}

output "network_id" {
  description = "Full resource ID of the provisioned VPC network."
  value       = module.vpc_network.network_id
}

output "network_self_link" {
  description = "Self-link URI of the provisioned VPC network."
  value       = module.vpc_network.network_self_link
}

output "firewall_name" {
  description = "Name of the provisioned VPC firewall rule."
  value       = module.firewall_rule.firewall_name
}

output "firewall_id" {
  description = "Full resource ID of the provisioned VPC firewall rule."
  value       = module.firewall_rule.firewall_id
}

output "firewall_self_link" {
  description = "Self-link URI of the provisioned VPC firewall rule."
  value       = module.firewall_rule.firewall_self_link
}

output "effective_allow_rules" {
  description = "Active allow protocol/port policy currently enforced by Terraform."
  value       = var.allow_rules
}

output "gcloud_verify_command" {
  description = "Ready-to-run gcloud command to inspect the live firewall rule configuration."
  value       = "gcloud compute firewall-rules describe ${module.firewall_rule.firewall_name} --project=${var.project_id}"
}

output "logs_explorer_firewall_query" {
  description = "Logs Explorer query for auditing firewall hits (requires enable_firewall_logging = true)."
  value       = <<-EOT
    resource.type="gce_subnetwork"
    log_name="projects/${var.project_id}/logs/compute.googleapis.com%2Ffirewall"
    jsonPayload.rule_details.reference="network:${module.vpc_network.network_name}/firewall:${module.firewall_rule.firewall_name}"
  EOT
}
