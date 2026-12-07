resource "google_compute_firewall" "this" {
  project     = var.project_id
  name        = var.firewall_name
  description = var.description
  network     = var.network_name
  direction   = "INGRESS"
  priority    = var.priority

  source_tags   = length(var.source_tags) > 0 ? var.source_tags : null
  source_ranges = length(var.source_ranges) > 0 ? var.source_ranges : null
  target_tags   = length(var.target_tags) > 0 ? var.target_tags : null

  dynamic "allow" {
    for_each = var.allow_rules
    content {
      protocol = allow.value.protocol
      ports    = length(coalesce(allow.value.ports, [])) > 0 ? allow.value.ports : null
    }
  }

  dynamic "log_config" {
    for_each = var.enable_logging ? [1] : []
    content {
      metadata = var.log_metadata
    }
  }
}
