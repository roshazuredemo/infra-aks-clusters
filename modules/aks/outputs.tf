output "cluster_id" {
  description = "Resource ID of the AKS cluster."
  value       = azurerm_kubernetes_cluster.this.id
}

output "cluster_name" {
  description = "Name of the AKS cluster."
  value       = azurerm_kubernetes_cluster.this.name
}

output "cluster_fqdn" {
  description = "Private FQDN of the AKS API server. Only reachable from within the VNet or via ExpressRoute."
  value       = azurerm_kubernetes_cluster.this.private_fqdn
}

output "node_resource_group" {
  description = "Auto-generated resource group containing AKS node VMs. Do not manually modify resources in this group."
  value       = azurerm_kubernetes_cluster.this.node_resource_group
}

output "oidc_issuer_url" {
  description = "OIDC issuer URL. Required when creating Federated Identity Credentials for Workload Identity (app pods → AKV)."
  value       = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

output "kubelet_identity_object_id" {
  description = "Object ID of the kubelet Managed Identity. Provide to Cloud Team to assign AcrPull role on ACR."
  value       = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
}

output "kube_config_raw" {
  description = "Raw kubeconfig. Sensitive — never log or print. Use via AKV-backed distribution to VDI hosts."
  value       = azurerm_kubernetes_cluster.this.kube_config_raw
  sensitive   = true
}

output "node_subnet_id" {
  description = "Resource ID of the node subnet (resolved from data source)."
  value       = data.azurerm_subnet.nodes.id
}

output "user_node_pool_ids" {
  description = "Map of user node pool names to their resource IDs."
  value       = { for k, v in azurerm_kubernetes_cluster_node_pool.user : k => v.id }
}

output "network_profile" {
  description = "Resolved network configuration applied to the cluster."
  value = {
    plugin      = "azure"
    plugin_mode = "overlay"
    policy      = "azure"
    pod_cidr    = var.network.pod_cidr
    service_cidr = var.network.service_cidr
  }
}
