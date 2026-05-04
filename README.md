# infra-aks-clusters

Terraform project for provisioning private AKS clusters on the Azure `newzealandnorth` platform.

Built on clean `azurerm` provider primitives. No third-party modules. No AVM wrappers.
Every resource is explicit, readable, and fully owned by this repository.

---

## Design Decisions

| Decision | What was chosen | Why |
|----------|----------------|-----|
| Network plugin | Azure CNI Overlay | Reduces VNet IP consumption vs standard CNI. Pods use a private CIDR, only nodes consume VNet IPs. GA since 2023. |
| Network policy | Azure Network Policy | Native to Azure CNI, no additional DaemonSet required. |
| Node OS | Azure Linux (CBL-Mariner) | Microsoft's recommended AKS node OS. Minimal footprint, automatic security patching. |
| OS disk | Ephemeral (where VM cache allows) | Faster node startup, no managed disk cost, local NVMe speed. |
| Egress | `userDefinedRouting` | No public egress. All traffic routes via Hub Firewall. |
| Identity | User-assigned Managed Identity | Pre-provisioned by Cloud Team. SPN cannot assign roles. |
| Add-ons | None | All operators deployed via Layer 3 CloudBees pipelines (P1). |
| Module source | `hashicorp/azurerm` provider only | No AVM, no third-party. Fully owned, readable, stable. |

---

## Project Structure

```
infra-aks-clusters/
├── modules/
│   ├── aks/                    # AKS cluster + node pools
│   └── acr/                    # Azure Container Registry + Private Endpoint
├── environments/
│   ├── dev-single-stack/       # 1 AZ, minimal sizing, auto-apply
│   ├── test-full-stack/        # 3 AZs, HA, approval gate
│   └── prod-full-stack/        # 3 AZs, production sizing, lock, approval gate
├── pipelines/
│   └── Jenkinsfile             # CloudBees declarative pipeline
└── scripts/
    ├── tf-init.sh
    ├── tf-plan.sh
    └── tf-apply.sh
```

---

## Cluster Variants

| Variant | AZs | System pool | User pool | Use case |
|---------|-----|-------------|-----------|---------|
| `single-stack` | 1 | 2 × Standard_D4s_v3 | 2 × Standard_D4s_v3 | Dev, lightweight test |
| `full-stack` | 3 | 3 × Standard_D4s_v3 | 3–6 × Standard_D8s_v3 | Multi-stack test, production |

---

## Prerequisites (Cloud Team)

The following must exist **before** running any pipeline:

- [ ] Resource Group
- [ ] VNet with AKS Node Subnet (sized for nodes only — CNI Overlay means pods don't consume VNet IPs)
- [ ] Private Endpoint Subnet
- [ ] User-Assigned Managed Identity — control plane
- [ ] User-Assigned Managed Identity — kubelet (node identity)
- [ ] Private DNS Zone: `privatelink.newzealandnorth.azmk8s.io`
- [ ] Private DNS Zone: `privatelink.azurecr.io`
- [ ] Route Table on Node Subnet pointing default route to Hub Firewall (required for `userDefinedRouting`)
- [ ] Firewall rule: CloudBees Agent Pool → Azure ARM API (port 443)
- [ ] **Post-provisioning**: `AcrPull` role — kubelet MI → ACR (SPN cannot assign roles)

---

## CloudBees Credentials

| Credential ID | Type | Value |
|--------------|------|-------|
| `azure-client-id` | Secret Text | SPN Application ID |
| `azure-client-secret` | Secret Text | SPN Client Secret |
| `azure-subscription-id` | Secret Text | Subscription ID |
| `azure-tenant-id` | Secret Text | Entra ID Tenant ID |
| `tfe-api-token` | Secret Text | TFE API token for module registry |

---

## Adding a New Environment

1. `cp -r environments/dev-single-stack environments/my-new-env`
2. Update `backend.tf` — new TFE workspace name
3. Update `locals.tf` — `cluster_variant`, `availability_zones`, naming
4. Update `terraform.tfvars` — resource group, network, identity values (or TFE variable set)
5. Update `environments/my-new-env/main.tf` — adjust node sizing
6. Add environment name to `ENVIRONMENT` choices in `pipelines/Jenkinsfile`
7. Raise a PR — plan runs automatically, apply requires approval
