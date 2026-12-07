# GCP VPC Firewall Change Management with Terraform (IaC)

A modular, declarative Terraform portfolio project based on the **Google Cloud Cybersecurity Certificate** hands-on lab (**"Change Firewall Rules using Terraform and Cloud Shell"**). It transforms manual Cloud Shell quickstart steps into reusable Terraform modules that provision a Google Cloud VPC network (`test-network-<suffix>`) and stateful ingress firewall rule (`test-firewall-<suffix>`), then demonstrates **zero-downtime declarative firewall hardening** (narrowing overly permissive ports, adding `target_tags` micro-segmentation, and enabling Firewall Rules Logging) with full drift detection.

- **Stack:** Terraform (`>= 1.5.0`), Google Cloud Provider (`~> 6.0`), VPC Networking, Cloud Firewall Rules, Cloud Logging, Bash
- **Security Objective:** Replace ad-hoc console firewall edits with version-controlled, peer-reviewable, idempotent **Infrastructure as Code (IaC)** and least-privilege network policy evolution.

---

## Animated Network & Packet Flow

![Animated Network & Packet Flow](docs/packet-flow.svg)

> **Raster GIF Export:** A multi-frame animated `.gif` (`docs/packet-flow.gif`) depicting the same 4-phase control-plane and data-plane lifecycle is generated via `python3 scripts/generate_packet_flow_gif.py` for LinkedIn posts and slide decks.

---

## Architecture & Policy Evaluation

```mermaid
flowchart LR
    subgraph IaC["IaC Control Plane (Terraform / Cloud Shell)"]
        TF["Terraform CLI<br/>init • plan • apply"]
        State[("Terraform State<br/>(Desired vs Live Diff)")]
        TF <--> State
    end

    subgraph GCP["Google Cloud Project"]
        API["Compute Engine API<br/>compute.googleapis.com"]

        subgraph VPC["VPC Network: test-network-suffix"]
            SrcVM["Source Workloads<br/>Network Tag: web"]

            subgraph FW["VPC Firewall: test-firewall-suffix (INGRESS)"]
                Phase1["Baseline Lab Rule<br/>ICMP + TCP: 80, 8080, 1000-2000<br/>source_tags: [web]"]
                Phase2["Hardened Change (In-Place Update)<br/>TCP: 443 | target_tags: [app-tier]<br/>Firewall Logging: ENABLED"]
                Eval{"Stateful Packet<br/>Evaluation<br/>(Priority 1000)"}
            end

            TargetVM["Target Workloads<br/>(VPC Internal / app-tier)"]
            Drop(["Implicit Deny Ingress<br/>Priority 65535 (Dropped)"])
        end

        Logs["Cloud Logging<br/>compute.googleapis.com/firewall"]
    end

    TF -->|"1. Enable API & Reconcile"| API
    API -->|"2. Create VPC & Apply Rule Diff"| FW
    SrcVM -->|"3. Tagged Ingress Traffic"| Eval
    Phase1 -.-> Eval
    Phase2 --> Eval
    Eval -->|"Permitted Flow"| TargetVM
    Eval -.->|"Untagged / Blocked Port"| Drop
    FW -.->|"4. Audit Telemetry (ALLOWED / DENIED)"| Logs

    classDef iac fill:#e8f0fe,stroke:#1a73e8,stroke-width:2px,color:#174ea6
    classDef api fill:#e0f2fe,stroke:#0284c7,stroke-width:2px,color:#0c4a6e
    classDef baseline fill:#fef7e0,stroke:#f9ab00,stroke-width:2px,color:#b06000
    classDef hardened fill:#e6f4ea,stroke:#1e8e3e,stroke-width:2px,color:#137333
    classDef deny fill:#fce8e6,stroke:#d93025,stroke-width:2px,color:#a50e0e
    classDef vm fill:#f1f5f9,stroke:#475569,stroke-width:2px,color:#0f172a
    classDef logs fill:#f3e8fd,stroke:#8430ce,stroke-width:2px,color:#681da8

    class TF,State iac
    class API api
    class Phase1 baseline
    class Phase2,Eval hardened
    class Drop deny
    class SrcVM,TargetVM vm
    class Logs logs
```

---

## Declarative Change Management Lifecycle

```mermaid
sequenceDiagram
    autonumber
    actor SecEng as Security Engineer
    participant TF as Terraform CLI
    participant API as GCP Compute API
    participant FW as VPC Firewall Engine
    participant Logs as Cloud Logging

    Note over SecEng,Logs: Phase 1 — Baseline Provisioning (Lab Tasks 1-3)
    SecEng->>TF: terraform init && terraform plan
    TF-->>SecEng: Plan: + google_compute_network, + google_compute_firewall
    SecEng->>TF: terraform apply
    TF->>API: Enable compute.googleapis.com & create test-network
    TF->>API: Create test-firewall (ICMP, TCP 80/8080/1000-2000, source_tags=["web"])
    API->>FW: Activate ingress rule at priority 1000
    SecEng->>API: Verify via gcloud compute networks & firewall-rules describe

    Note over SecEng,Logs: Phase 2 — Declarative Firewall Change (Hardening Update)
    SecEng->>TF: Update allow_rules (TCP 443 only), add target_tags & enable logging
    SecEng->>TF: terraform plan
    TF-->>SecEng: Plan: 0 to add, 1 to change (~ in-place firewall update), 0 to destroy
    SecEng->>TF: terraform apply
    TF->>API: PATCH google_compute_firewall (zero-downtime rule update)
    API->>FW: Enforce narrow TCP/443 policy & stream hits
    FW->>Logs: Emit Firewall Rules Logs (rule_details + disposition)

    Note over SecEng,Logs: Phase 3 — Drift Check & Ephemeral Teardown
    SecEng->>TF: terraform plan (Verify zero infrastructure drift)
    TF-->>SecEng: No changes. Infrastructure matches configuration.
    SecEng->>TF: terraform destroy
    TF->>API: Delete firewall rule & custom VPC network cleanly
```

---

## Repository Structure

```text
gcp-terraform-firewall-iac/
├── .gitignore                          # Excludes Terraform state, .terraform/, local tfvars, and credentials
├── README.md                           # Architecture diagrams, under-the-hood mechanics, challenges, and usage guide
├── versions.tf                         # Terraform CLI (>= 1.5.0) and Google/Random provider version constraints
├── providers.tf                        # Google Cloud provider configuration
├── variables.tf                        # Parameterized inputs with types, validations, and safe lab defaults
├── main.tf                             # Root composition: API enablement, VPC module, and Firewall Rule module
├── outputs.tf                          # Exported resource IDs, rule summaries, and gcloud / Logs Explorer commands
├── terraform.tfvars.example            # Sanitized example variable definitions (Baseline vs Hardened options)
├── modules/
│   ├── vpc_network/                    # Reusable VPC network module
│   │   ├── main.tf                     # google_compute_network resource (custom or auto-subnet mode)
│   │   ├── variables.tf                # VPC module input variables
│   │   └── outputs.tf                  # VPC network ID, name, and self_link outputs
│   └── firewall_rule/                  # Reusable declarative VPC firewall rule module
│       ├── main.tf                     # Dynamic allow blocks, tag/range scoping, and optional Firewall Rules Logging
│       ├── variables.tf                # Firewall module input variables with validations
│       └── outputs.tf                  # Firewall rule ID, name, priority, and self_link outputs
├── examples/
│   ├── basic/
│   │   └── main.tf                     # Exact baseline lab configuration (ICMP + TCP 80/8080/1000-2000, source_tags=["web"])
│   └── hardened/
│       └── main.tf                     # Declarative change workflow (TCP 443 only, target_tags scoped, logging enabled)
├── docs/
│   ├── packet-flow.svg                 # Zero-dependency GitHub-native animated SVG topology & packet flow
│   └── packet-flow.gif                 # Multi-frame animated GIF (auto-generated by scripts/generate_packet_flow_gif.py)
└── scripts/
    ├── generate_packet_flow_gif.py     # Pillow script to render docs/packet-flow.gif
    └── verify-firewall.sh              # Non-declarative gcloud verification & drift-check helper script
```

---

## What Really Happens Under the Hood

1. **API Activation Order & Dependency Graph**
   - Creating a VPC or firewall rule against a fresh GCP project fails if `compute.googleapis.com` is not yet enabled. Declaring `google_project_service.compute` with `disable_on_destroy = false` and linking both modules via `depends_on` guarantees deterministic provisioning while preventing `terraform destroy` from breaking other Compute resources in the project.
   - Because `module.firewall_rule` consumes `module.vpc_network.network_name`, Terraform automatically builds a Directed Acyclic Graph (DAG): it creates the VPC before the firewall rule on `apply`, and deletes the firewall rule before the VPC on `destroy`.

2. **In-Place `PATCH` vs. Force-Replace Behavior**
   - Modifying `allow`, `priority`, `source_tags`, `target_tags`, `description`, or `log_config` on `google_compute_firewall` triggers an **in-place API `PATCH`** (`~ update in-place` in `terraform plan`)—allowing zero-downtime firewall hardening.
   - Changing `name` or `network` forces resource destruction and recreation (`-/+ destroy and then create replacement`), which can temporarily drop traffic unless `create_before_destroy` is configured.

3. **How `source_tags` Actually Works in GCP VPC Firewalls**
   - Unlike `source_ranges` (IPv4 CIDRs), `source_tags = ["web"]` **only matches traffic originating from VM instances within the same VPC (or peered VPCs)** carrying the `web` network tag. External internet traffic cannot carry GCP network tags and is silently rejected by the implied `deny all ingress` rule (`priority 65535`).
   - Omitting `target_tags` applies the rule to **every VM in the VPC**. Adding `target_tags = ["app-tier"]` in Phase 2 introduces micro-segmentation so only intended backend workloads accept connections from `web` instances.

4. **Auto-Mode vs. Custom-Mode VPC Security**
   - Upstream quickstarts omit `auto_create_subnetworks`, causing GCP to default to `true` and spawn subnets in every region automatically. This module defaults `auto_create_subnetworks = false` (custom-mode VPC) for clean IPAM and least-privilege network design, while preserving an `examples/basic` override for exact lab parity.

---

## Core Challenges & Pitfalls (Lessons Learned)

| Challenge | Root Cause | Solution Implemented |
| :--- | :--- | :--- |
| **HCL argument naming (`source_tags` vs `source-tags`)** | Hyphenated CLI flags (`--source-tags`) do not translate directly to Terraform HCL attributes. | Enforced snake_case `source_tags` with explicit type validation in `modules/firewall_rule/variables.tf`. |
| **GCP rejects `ports` on `icmp` allow blocks** | Passing an empty list `ports = []` or non-null ports for `protocol = "icmp"` fails Compute API validation. | Dynamic `allow` block conditionally sets `ports = length(coalesce(allow.value.ports, [])) > 0 ? allow.value.ports : null`. |
| **Overly broad baseline port range (`1000-2000`) & missing `target_tags`** | Quickstart examples prioritize simplicity over least privilege, opening 1,001 TCP ports to all VPC instances. | Added `examples/hardened/main.tf` and Phase 2 `terraform.tfvars.example` overrides demonstrating in-place tightening to `TCP/443`, `target_tags = ["app-tier"]`, and Firewall Rules Logging. |
| **Hardcoded project IDs & state leakage** | Ephemeral lab `export GOOGLE_CLOUD_PROJECT=...` values and local `terraform.tfstate` files can leak sensitive environment metadata if committed. | Parameterized `project_id` via `variables.tf`, supplied sanitized `terraform.tfvars.example`, and excluded `*.tfstate*` and `*.tfvars` in `.gitignore`. |
| **Tag-spoofing risk in multi-team projects** | Any IAM principal with `compute.instances.setTags` can attach the `"web"` network tag to a VM to inherit firewall access. | Documented production upgrade path: migrate from network tags to **IAM-governed Secure Tags** or **Service Account–based firewall rules** (`source_service_accounts` / `target_service_accounts`). |

---

## Usage & Reference

### Prerequisites
- [Terraform](https://developer.hashicorp.com/terraform/install) `>= 1.5.0`
- [Google Cloud CLI (`gcloud`)](https://cloud.google.com/sdk/docs/install) authenticated (`gcloud auth application-default login`)
- IAM permissions on target sandbox project: `roles/compute.networkAdmin`, `roles/compute.securityAdmin`, and `roles/serviceusage.serviceUsageAdmin`

### Phase 1: Deploy Baseline Lab Infrastructure

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and set your sandbox project_id

terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=baseline.tfplan
terraform apply baseline.tfplan
```

### Verify Live GCP Resources & Check for Drift (Non-Declarative)

```bash
./scripts/verify-firewall.sh
```

Or run the generated `gcloud` output command directly:

```bash
$(terraform output -raw gcloud_verify_command)
```

### Phase 2: Change Firewall Rules Declaratively (In-Place Hardening)

Uncomment the Phase 2 block in `terraform.tfvars` (or pass inline overrides) to narrow the rule to `TCP/443`, scope `target_tags = ["app-tier"]`, lower priority to `900`, and enable Firewall Rules Logging:

```bash
terraform plan \
  -var='firewall_priority=900' \
  -var='target_tags=["app-tier"]' \
  -var='enable_firewall_logging=true' \
  -var='allow_rules=[{protocol="tcp",ports=["443"]}]'
```

Inspect the diff (`~ update in-place` — `0 to add, 1 to change, 0 to destroy`), then apply:

```bash
terraform apply \
  -var='firewall_priority=900' \
  -var='target_tags=["app-tier"]' \
  -var='enable_firewall_logging=true' \
  -var='allow_rules=[{protocol="tcp",ports=["443"]}]'
```

Retrieve the ready-to-use Cloud Logging query to audit firewall rule hits:

```bash
terraform output -raw logs_explorer_firewall_query
```

### Teardown

```bash
terraform destroy
```

---

## Inputs

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `project_id` | `string` | *(required)* | Target Google Cloud Project ID. |
| `region` | `string` | `"us-central1"` | Default GCP region for the provider. |
| `enable_compute_api` | `bool` | `true` | Automatically enables `compute.googleapis.com` before provisioning. |
| `name_suffix` | `string` | `""` | Optional suffix; auto-generates an 8-char random hex suffix when empty. |
| `network_name_prefix` | `string` | `"test-network"` | Prefix for the VPC network name. |
| `auto_create_subnetworks` | `bool` | `false` | `false` creates a custom-mode VPC (best practice); `true` matches upstream auto-subnet quickstart. |
| `routing_mode` | `string` | `"REGIONAL"` | VPC routing mode (`REGIONAL` or `GLOBAL`). |
| `firewall_name_prefix` | `string` | `"test-firewall"` | Prefix for the VPC firewall rule name. |
| `firewall_description` | `string` | `"Declarative VPC ingress firewall rule managed by Terraform"` | Firewall rule description. |
| `firewall_priority` | `number` | `1000` | Rule priority (`0–65535`; lower integer = higher precedence). |
| `allow_rules` | `list(object)` | `ICMP + TCP 80,8080,1000-2000` | Dynamic list of `{ protocol, ports }` allow blocks. |
| `source_tags` | `list(string)` | `["web"]` | Source network tags allowed to initiate ingress traffic. |
| `source_ranges` | `list(string)` | `[]` | Optional source IPv4 CIDR ranges. |
| `target_tags` | `list(string)` | `[]` | Optional destination VM network tags for micro-segmentation. |
| `enable_firewall_logging` | `bool` | `false` | Enables Firewall Rules Logging (`compute.googleapis.com/firewall`). |
| `firewall_log_metadata` | `string` | `"INCLUDE_ALL_METADATA"` | Log verbosity (`INCLUDE_ALL_METADATA` or `EXCLUDE_ALL_METADATA`). |

## Outputs

| Name | Description |
| :--- | :--- |
| `network_name` | Name of the provisioned VPC network (`test-network-<suffix>`). |
| `network_id` | Full GCP resource ID of the VPC network. |
| `network_self_link` | Self-link URI of the VPC network. |
| `firewall_name` | Name of the provisioned VPC firewall rule (`test-firewall-<suffix>`). |
| `firewall_id` | Full GCP resource ID of the firewall rule. |
| `firewall_self_link` | Self-link URI of the firewall rule. |
| `effective_allow_rules` | Active protocol/port allow blocks enforced by Terraform. |
| `gcloud_verify_command` | Ready-to-run `gcloud compute firewall-rules describe` verification command. |
| `logs_explorer_firewall_query` | Pre-built Logs Explorer query for inspecting firewall rule hits. |

---

## Security & Public Portfolio Hygiene

- Before pushing to a public GitHub repository, verify no real GCP Project IDs, Qwiklabs credentials, service account JSON keys, `.tfvars` files, or `terraform.tfstate*` files are staged (`git status`).
- In production environments, store Terraform state remotely in an encrypted, versioned GCS backend with uniform bucket-level access and pair this module with Policy-as-Code CI gates (`Checkov` / `OPA`) to block overly permissive port ranges before merge.
