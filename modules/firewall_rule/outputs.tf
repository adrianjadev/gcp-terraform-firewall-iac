output "firewall_name" {
  description = "Provisioned firewall rule name."
  value       = google_compute_firewall.this.name
}

output "firewall_id" {
  description = "Provisioned firewall rule ID."
  value       = google_compute_firewall.this.id
}

output "firewall_self_link" {
  description = "Provisioned firewall rule self_link."
  value       = google_compute_firewall.this.self_link
}

output "priority" {
  description = "Effective firewall priority."
  value       = google_compute_firewall.this.priority
}
