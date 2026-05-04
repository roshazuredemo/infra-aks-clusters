variable "location" {
  description = "Azure region."
  type        = string
  default     = "newzealandnorth"
}

variable "environment" {
  description = "Environment identifier."
  type        = string
  default     = "dev"
}

variable "resource_group_name" {
  description = "Existing resource group name."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version. Pinned — update intentionally via PR."
  type        = string
  default     = "1.30"
}

# ===========================================================================
# Network — IDs of existing resources (Cloud Team / infra-common provisioned)
# ===========================================================================

variable "node_subnet_id" {
  description = "Resource ID of the existing AKS Node Subnet."
  type        = string
}

variable "private_endpoint_subnet_id" {
  description = "Resource ID of the existing Private Endpoint Subnet."
  type        = string
}

variable "aks_private_dns_zone_id" {
  description = "Resource ID of the existing AKS Private DNS Zone."
  type        = string
}

variable "acr_private_dns_zone_id" {
  description = "Resource ID of the existing ACR Private DNS Zone (privatelink.azurecr.io)."
  type        = string
}

variable "service_cidr" {
  description = "Kubernetes service CIDR. Must not overlap VNet or on-prem address space."
  type        = string
  default     = "172.16.0.0/16"
}

variable "dns_service_ip" {
  description = "Kubernetes DNS service IP. Must be within service_cidr."
  type        = string
  default     = "172.16.0.10"
}

variable "pod_cidr" {
  description = "Pod CIDR for Azure CNI Overlay. Private range — not routed to VNet or on-prem."
  type        = string
  default     = "192.168.0.0/16"
}

# ===========================================================================
# Identity — pre-provisioned by Cloud Team
# ===========================================================================

variable "control_plane_identity_id" {
  description = "Resource ID of the control plane User-Assigned Managed Identity."
  type        = string
}

variable "kubelet_identity_id" {
  description = "Resource ID of the kubelet User-Assigned Managed Identity."
  type        = string
}

variable "kubelet_identity_client_id" {
  description = "Client ID of the kubelet Managed Identity."
  type        = string
}

variable "kubelet_identity_object_id" {
  description = "Object ID of the kubelet Managed Identity."
  type        = string
}

# ===========================================================================
# Access
# ===========================================================================

variable "admin_group_object_ids" {
  description = "Entra ID group Object IDs for cluster-admin. Break-glass groups only."
  type        = list(string)
  default     = []
}

# ===========================================================================
# Tags
# ===========================================================================

variable "extra_tags" {
  description = "Additional tags merged into common_tags. Use for cost centre, project codes, etc."
  type        = map(string)
  default     = {}
}
