#!/usr/bin/env bash
set -euo pipefail

# Non-declarative verification helper for validating live GCP VPC & Firewall state
# Usage:
#   ./scripts/verify-firewall.sh <project_id> <network_name> <firewall_name>
# Or run from repo root after `terraform apply` with no arguments to auto-read Terraform outputs.

if [[ $# -eq 3 ]]; then
  PROJECT_ID="$1"
  NETWORK_NAME="$2"
  FIREWALL_NAME="$3"
elif [[ $# -eq 0 ]]; then
  command -v terraform >/dev/null 2>&1 || { echo "Error: terraform not found in PATH."; exit 1; }
  NETWORK_NAME="$(terraform output -raw network_name)"
  FIREWALL_NAME="$(terraform output -raw firewall_name)"
  PROJECT_ID="$(gcloud config get-value project 2>/dev/null || true)"
  if [[ -z "$PROJECT_ID" ]]; then
    echo "Error: Pass <project_id> <network_name> <firewall_name> or set default gcloud project."
    exit 1
  fi
else
  echo "Usage: $0 [<project_id> <network_name> <firewall_name>]"
  exit 1
fi

echo "==> [1/3] Verifying VPC Network: $NETWORK_NAME (Project: $PROJECT_ID)"
gcloud compute networks describe "$NETWORK_NAME" \
  --project="$PROJECT_ID" \
  --format="table(name,autoCreateSubnetworks,routingConfig.routingMode,creationTimestamp)"

echo ""
echo "==> [2/3] Verifying Firewall Rule Policy: $FIREWALL_NAME"
gcloud compute firewall-rules describe "$FIREWALL_NAME" \
  --project="$PROJECT_ID" \
  --format="yaml(name,network,direction,priority,allowed,sourceTags,sourceRanges,targetTags,logConfig)"

echo ""
echo "==> [3/3] Checking for Infrastructure Drift (terraform plan -detailed-exitcode)"
if command -v terraform >/dev/null 2>&1 && [[ -f "terraform.tfstate" ]]; then
  set +e
  terraform plan -detailed-exitcode -input=false >/dev/null
  EXIT_CODE=$?
  set -e
  if [[ $EXIT_CODE -eq 0 ]]; then
    echo "PASS: Zero drift detected. Live GCP state matches Terraform configuration."
  elif [[ $EXIT_CODE -eq 2 ]]; then
    echo "WARN: Drift or pending configuration changes detected. Run 'terraform plan' to inspect."
  else
    echo "ERROR: terraform plan failed with exit code $EXIT_CODE."
    exit "$EXIT_CODE"
  fi
else
  echo "INFO: Skipping local drift check (run from Terraform root after apply to enable)."
fi
