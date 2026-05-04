# ===========================================================================
# Azure Container Registry
#
# Azure best practices applied:
#   - Premium SKU: required for Private Endpoints and zone redundancy
#   - Public network access disabled: no internet-facing registry (P2)
#   - Admin account disabled: auth via Managed Identity only (P3)
#   - Zone redundancy: replicated across AZs for resilience
#   - Retention policy: auto-clean untagged manifests (storage hygiene)
#   - Private Endpoint: projects ACR into Private Endpoint Subnet as private IP
#
# NOTE: AcrPull role assignment — kubelet MI → this ACR — must be performed
# manually by Cloud Team after provisioning. The pipeline SPN cannot assign
# roles (Decision D4/D5). Kubelet object ID is in the AKS module outputs.
# ===========================================================================

data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

resource "azurerm_container_registry" "this" {
  name                = var.acr_name
  resource_group_name = data.azurerm_resource_group.this.name
  location            = data.azurerm_resource_group.this.location

  # Premium required for Private Endpoints and zone redundancy
  sku = "Premium"

  # No public access — all push/pull via Private Endpoint (P2)
  public_network_access_enabled = false

  # Admin account disabled — Managed Identity auth only (P3)
  admin_enabled = false

  # Zone redundancy — replicates registry data across AZs
  zone_redundancy_enabled = true

  # Untagged manifest cleanup — prevents registry bloat over time
  retention_policy {
    days    = var.retention_days
    enabled = var.retention_days > 0
  }

  tags = var.tags
}

# ===========================================================================
# Private Endpoint
# Projects ACR into the Private Endpoint Subnet as a private IP address.
# DNS record is registered in the existing Private DNS Zone, making
# <acr>.azurecr.io resolve to the private IP from within the VNet and on-prem.
# ===========================================================================

resource "azurerm_private_endpoint" "acr" {
  name                = "pe-${var.acr_name}"
  location            = data.azurerm_resource_group.this.location
  resource_group_name = data.azurerm_resource_group.this.name
  subnet_id           = var.private_endpoint.subnet_id

  private_service_connection {
    name                           = "psc-${var.acr_name}"
    private_connection_resource_id = azurerm_container_registry.this.id
    subresource_names              = ["registry"]
    is_manual_connection           = false
  }

  # Registers the private IP in the existing Private DNS Zone
  # so <acr>.azurecr.io resolves to private IP from VNet and on-prem
  private_dns_zone_group {
    name                 = "pdz-acr"
    private_dns_zone_ids = [var.private_endpoint.dns_zone_id]
  }

  tags = var.tags
}
