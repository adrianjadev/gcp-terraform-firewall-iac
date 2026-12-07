resource "google_project_service" "compute" {
  count = var.enable_compute_api ? 1 : 0

  project            = var.project_id
  service            = "compute.googleapis.com"
  disable_on_destroy = false
}

resource "random_id" "suffix" {
  count = var.name_suffix == "" ? 1 : 0

  byte_length = 4
}

locals {
  effective_suffix = var.name_suffix != "" ? var.name_suffix : random_id.suffix[0].hex
  network_name     = "${var.network_name_prefix}-${local.effective_suffix}"
  firewall_name    = "${var.firewall_name_prefix}-${local.effective_suffix}"
}

module "vpc_network" {
  source = "./modules/vpc_network"

  project_id              = var.project_id
  network_name            = local.network_name
  auto_create_subnetworks = var.auto_create_subnetworks
  routing_mode            = var.routing_mode

  depends_on = [google_project_service.compute]
}

module "firewall_rule" {
  source = "./modules/firewall_rule"

  project_id      = var.project_id
  firewall_name   = local.firewall_name
  description     = var.firewall_description
  network_name    = module.vpc_network.network_name
  priority        = var.firewall_priority
  allow_rules     = var.allow_rules
  source_tags     = var.source_tags
  source_ranges   = var.source_ranges
  target_tags     = var.target_tags
  enable_logging  = var.enable_firewall_logging
  log_metadata    = var.firewall_log_metadata

  depends_on = [google_project_service.compute]
}
