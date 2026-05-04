# ===========================================================================
# User Node Pools
#
# Application workloads are scheduled here, not on the system pool.
# Each pool entry in var.user_node_pools creates one azurerm_kubernetes_cluster_node_pool.
#
# Best practices applied:
#   - Azure Linux OS (same as system pool — consistent patching)
#   - Ephemeral OS disk (same benefits as system pool)
#   - mode = "User" — workload pods land here, system pods stay on system pool
#   - upgrade_settings max_surge = "33%" — faster upgrades with 3-node pools
#   - lifecycle ignore_changes node_count — autoscaler/KEDA manages replicas
# ===========================================================================

resource "azurerm_kubernetes_cluster_node_pool" "user" {
  for_each = var.user_node_pools

  name                  = each.key
  kubernetes_cluster_id = azurerm_kubernetes_cluster.this.id

  # Azure Linux — consistent with system pool, same security patch cadence
  os_type = "Linux"
  os_sku  = "AzureLinux"
  vm_size = each.value.vm_size

  # Ephemeral disk
  os_disk_type    = each.value.os_disk_type
  os_disk_size_gb = each.value.os_disk_size_gb

  # Higher pod density with CNI Overlay
  max_pods = each.value.max_pods

  # Scale settings
  auto_scaling_enabled = each.value.enable_auto_scaling
  node_count           = each.value.enable_auto_scaling ? null : each.value.node_count
  min_count            = each.value.enable_auto_scaling ? each.value.min_count : null
  max_count            = each.value.enable_auto_scaling ? each.value.max_count : null

  # Inherit node subnet from cluster
  vnet_subnet_id = data.azurerm_subnet.nodes.id

  # Spread across same AZs as system pool
  zones = var.availability_zones

  # User pools run application workloads
  mode = "User"

  # Labels — merged with environment metadata
  node_labels = merge(
    {
      "node-pool"   = each.key
      "environment" = var.environment
    },
    each.value.node_labels
  )

  # Optional taints (e.g. dedicated GPU, batch-only nodes)
  node_taints = each.value.node_taints

  # 33% surge supports rolling updates without capacity shortage in 3-node pools
  upgrade_settings {
    max_surge = "33%"
  }

  tags = var.tags

  lifecycle {
    # Autoscaler and KEDA manage node_count — ignore drift
    ignore_changes = [node_count]
  }
}
