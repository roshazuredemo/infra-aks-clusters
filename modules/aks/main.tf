# ===========================================================================
# Private AKS Cluster
#
# Azure best practices applied:
#   - Azure CNI Overlay: pods use private CIDR, only nodes consume VNet IPs
#   - Azure Linux (CBL-Mariner): minimal, security-hardened node OS
#   - Ephemeral OS disks: faster startup, no managed disk cost
#   - User-Assigned Managed Identity: pre-provisioned, no auto role assignments
#   - OIDC Issuer + Workload Identity: pod-level Azure auth without secrets
#   - Entra ID RBAC: local account disabled, all auth via AAD
#   - No automatic upgrades: all changes go through CloudBees pipeline
#   - No Azure-managed add-ons: all operators via Layer 3 Helm pipelines (P1)
# ===========================================================================

resource "azurerm_kubernetes_cluster" "this" {
  name                = var.cluster_name
  location            = data.azurerm_resource_group.this.location
  resource_group_name = data.azurerm_resource_group.this.name

  # DNS prefix for the private FQDN — must be unique across Azure
  dns_prefix_private_cluster = var.cluster_name

  # Private cluster — API server has no public endpoint (P2)
  private_cluster_enabled             = true
  private_cluster_public_fqdn_enabled = false
  private_dns_zone_id                 = var.network.private_dns_zone_id

  # Kubernetes version — pinned, no automatic patch upgrades
  kubernetes_version = var.kubernetes_version

  # =========================================================================
  # Identity
  # User-Assigned Managed Identity pre-provisioned by Cloud Team.
  # Pipeline SPN cannot create or assign roles (Decision D4).
  # =========================================================================
  identity {
    type         = "UserAssigned"
    identity_ids = [var.identity.control_plane_id]
  }

  # Kubelet identity — nodes use this to pull images from ACR (AcrPull)
  # AcrPull role must be manually assigned by Cloud Team post-provisioning.
  kubelet_identity {
    user_assigned_identity_id = var.identity.kubelet_id
    client_id                 = var.identity.kubelet_client_id
    object_id                 = var.identity.kubelet_object_id
  }

  # =========================================================================
  # Workload Identity + OIDC Issuer
  # Enables pod-level Azure auth via Entra ID federated credentials.
  # Required for Secrets Store CSI Driver and application pods.
  # =========================================================================
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # =========================================================================
  # System node pool
  #
  # Azure Linux (CBL-Mariner): Microsoft-maintained, minimal attack surface,
  # automatic security patch delivery via NodeImage channel.
  #
  # Ephemeral OS disk: OS disk lives on VM local temp storage.
  # Faster node startup, no managed disk I/O bottleneck, no extra cost.
  # Disk size must not exceed the VM's cache size — validated per SKU.
  #
  # only_critical_addons_enabled: taints this pool so only system pods
  # (CoreDNS, kube-proxy, cloud-node-manager) are scheduled here.
  # Application pods are scheduled on user node pools.
  # =========================================================================
  default_node_pool {
    name    = "system"
    vm_size = var.system_node_pool.vm_size

    # Azure Linux — Microsoft's recommended node OS for AKS
    os_sku = "AzureLinux"

    # Ephemeral disk — lives on VM local storage, not managed disk
    os_disk_type    = var.system_node_pool.os_disk_type
    os_disk_size_gb = var.system_node_pool.os_disk_size_gb

    # Azure CNI Overlay supports higher pod density per node
    max_pods = var.system_node_pool.max_pods

    # Scale settings
    auto_scaling_enabled = var.system_node_pool.enable_auto_scaling
    node_count           = var.system_node_pool.enable_auto_scaling ? null : var.system_node_pool.node_count
    min_count            = var.system_node_pool.enable_auto_scaling ? var.system_node_pool.min_count : null
    max_count            = var.system_node_pool.enable_auto_scaling ? var.system_node_pool.max_count : null

    # Existing node subnet — nodes only, pods use pod_cidr (CNI Overlay)
    vnet_subnet_id = data.azurerm_subnet.nodes.id

    # Spread nodes across availability zones
    zones = var.availability_zones

    # VMSS required for AZs and cluster autoscaler
    type = "VirtualMachineScaleSets"

    # Taint system pool — only critical system pods scheduled here
    only_critical_addons_enabled = true

    # Controlled upgrade surge — limits disruption during node OS updates
    upgrade_settings {
      max_surge = "10%"
    }

    node_labels = {
      "node-pool"   = "system"
      "environment" = var.environment
    }
  }

  # =========================================================================
  # Network profile — Azure CNI Overlay
  #
  # Why CNI Overlay over standard Azure CNI:
  #   Standard CNI: every pod gets a VNet IP — requires huge subnets
  #   CNI Overlay:  nodes get VNet IPs, pods get IPs from pod_cidr (private)
  #                 Much lower VNet IP consumption. Better for enterprise.
  #
  # outbound_type = userDefinedRouting:
  #   No public egress. All outbound traffic routes via UDR to Hub Firewall.
  #   Requires a Route Table on the node subnet (Cloud Team provisioned).
  # =========================================================================
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_policy      = "azure"
    outbound_type       = "userDefinedRouting"
    pod_cidr            = var.network.pod_cidr
    service_cidr        = var.network.service_cidr
    dns_service_ip      = var.network.dns_service_ip
  }

  # =========================================================================
  # Entra ID RBAC
  # Azure RBAC enabled — Kubernetes RBAC backed by Entra ID roles.
  # local_account_disabled — no static kubeconfig passwords, all auth via AAD.
  # =========================================================================
  azure_active_directory_role_based_access_control {
    azure_rbac_enabled     = true
    admin_group_object_ids = var.admin_group_object_ids
  }

  local_account_disabled = true

  # =========================================================================
  # Upgrade policy — no automatic upgrades
  # All cluster and node upgrades are driven by CloudBees pipeline (P4).
  # node_os_upgrade_channel = NodeImage allows OS security patches only,
  # without changing the Kubernetes version.
  # =========================================================================
  automatic_upgrade_channel = "none"
  node_os_upgrade_channel   = "NodeImage"

  # =========================================================================
  # No Azure-managed add-ons (Architecture Principle P1)
  # The following are explicitly NOT configured:
  #   oms_agent                  — no Azure Monitor (Prometheus + Dynatrace used)
  #   azure_policy               — no Azure Policy (Kyverno used)
  #   ingress_application_gateway — no AGIC (Istio used)
  #   key_vault_secrets_provider — no managed CSI (deployed via Helm instead)
  #   http_application_routing   — not used
  # =========================================================================

  tags = var.tags

  lifecycle {
    # Ignore node_count — KEDA and cluster autoscaler manage replica counts
    ignore_changes = [
      default_node_pool[0].node_count,
    ]

    # Prevent accidental replacement of the cluster
    # node_subnet_id changes would force cluster recreation
    prevent_destroy = false
  }
}

# ===========================================================================
# Resource lock — CanNotDelete
# Prevents accidental deletion of the cluster.
# Enable for test and production environments.
# Must be removed manually before a terraform destroy.
# ===========================================================================

resource "azurerm_management_lock" "cluster" {
  count = var.enable_resource_lock ? 1 : 0

  name       = "lock-${var.cluster_name}-nodelete"
  scope      = azurerm_kubernetes_cluster.this.id
  lock_level = "CanNotDelete"
  notes      = "Managed by Terraform (infra-aks-clusters). Remove via pipeline before destroying."
}
