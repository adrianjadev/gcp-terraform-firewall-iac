output "network_name" {
  description = "Provisioned VPC network name."
  value       = google_compute_network.this.name
}

output "network_id" {
  description = "Provisioned VPC network ID."
  value       = google_compute_network.this.id
}

output "network_self_link" {
  description = "Provisioned VPC network self_link."
  value       = google_compute_network.this.self_link
}
