# ===========================================================================
# Core
# ===========================================================================

variable "cluster_name" {
  description = "AKS cluster name. Must be unique within the resource group."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]{1,63}$", var.cluster_name))
    error_message = "Cluster name must be 1-63 characters: alphanumeric and hyphens only."
  }
}

variable "location" {
  description = "Azure region. Must be newzealandnorth per platform policy."
  type        = string
  default     = "newzealandnorth"
}

variable "resource_group_name" {
  description = "Name of the existing resource group."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version. Pin to minor version (e.g. '1.30'). Patch upgrades managed separately."
  type        = string
  default     = "1.30"
}

variable "environment" {
  description = "Environment name used in tags and labels (dev, test, prod)."
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be one of: dev, test, prod."
  }
}

# ===========================================================================
# Network — grouped object keeps related config together
# ===========================================================================

variable "network" {
  description = "Network configuration. All subnet/DNS IDs reference existing resources provisioned by infra-common or Cloud Team."
  type = object({
    # Existing subnet for AKS nodes (nodes only — CNI Overlay means pods do not consume VNet IPs)
    node_subnet_id = string

    # Existing Private DNS Zone for AKS private API server
    private_dns_zone_id = string

    # Kubernetes service CIDR — must not overlap with VNet or on-prem address space
    service_cidr = string

    # Kubernetes DNS service IP — must be within service_cidr
    dns_service_ip = string

    # Pod CIDR — used by Azure CNI Overlay. Private range, not routed to VNet or on-prem.
    # Pods get IPs from here; only nodes consume VNet IPs.
    pod_cidr = optional(string, "192.168.0.0/16")
  })

  validation {
    condition     = can(cidrhost(var.network.service_cidr, 0))
    error_message = "network.service_cidr must be a valid CIDR block."
  }

  validation {
    condition     = can(cidrhost(var.network.pod_cidr, 0))
    error_message = "network.pod_cidr must be a valid CIDR block."
  }
}

# ===========================================================================
# Identity — existing Managed Identities, pre-provisioned by Cloud Team
# ===========================================================================

variable "identity" {
  description = "Existing User-Assigned Managed Identities. The pipeline SPN cannot create or assign roles — identities must be pre-provisioned."
  type = object({
    # Control plane identity — manages Azure resources on behalf of AKS
    control_plane_id = string

    # Kubelet identity — used by nodes to pull images from ACR
    kubelet_id        = string
    kubelet_client_id = string
    kubelet_object_id = string
  })
}

# ===========================================================================
# Access control
# ===========================================================================

variable "admin_group_object_ids" {
  description = "Entra ID group Object IDs granted cluster-admin. Use break-glass groups only — minimum required."
  type        = list(string)
  default     = []
}

# ===========================================================================
# Cluster variant — drives availability and resilience
# ===========================================================================

variable "availability_zones" {
  description = "Availability zones for all node pools. ['1'] = single-stack (dev/test). ['1','2','3'] = full-stack (prod/HA test)."
  type        = list(string)
  default     = ["1", "2", "3"]

  validation {
    condition     = length(var.availability_zones) == 1 || length(var.availability_zones) == 3
    error_message = "availability_zones must be ['1'] for single-stack or ['1','2','3'] for full-stack."
  }
}

# ===========================================================================
# System node pool
# Hosts system pods only (CoreDNS, kube-proxy, cloud-node-manager).
# Cannot be changed after cluster creation — size carefully.
# ===========================================================================

variable "system_node_pool" {
  description = "System node pool configuration. Runs critical system pods only. Cannot be changed post-provisioning."
  type = object({
    vm_size = string

    # Static count (used when auto-scaling disabled)
    node_count = optional(number, 2)

    # Auto-scaling
    enable_auto_scaling = optional(bool, false)
    min_count           = optional(number, 2)
    max_count           = optional(number, 4)

    # Disk — ephemeral preferred (faster startup, no extra cost)
    # Set os_disk_size_gb to fit within VM cache size. D4s_v3 cache = 100 GB.
    os_disk_type    = optional(string, "Ephemeral")
    os_disk_size_gb = optional(number, 100)

    # Max pods per node — CNI Overlay supports higher density
    max_pods = optional(number, 110)
  })

  default = {
    vm_size             = "Standard_D4s_v3"
    node_count          = 2
    enable_auto_scaling = false
    os_disk_type        = "Ephemeral"
    os_disk_size_gb     = 100
    max_pods            = 110
  }

  validation {
    condition     = contains(["Ephemeral", "Managed"], var.system_node_pool.os_disk_type)
    error_message = "os_disk_type must be 'Ephemeral' or 'Managed'. Ephemeral preferred for performance."
  }
}

# ===========================================================================
# User node pools
# Application workloads run here, not on the system pool.
# Map key = node pool name (max 12 chars, lowercase alphanumeric).
# ===========================================================================

variable "user_node_pools" {
  description = "Map of user node pool configurations. Key = pool name (max 12 chars, [a-z0-9])."
  type = map(object({
    vm_size = string

    node_count = optional(number, 2)

    enable_auto_scaling = optional(bool, false)
    min_count           = optional(number, 2)
    max_count           = optional(number, 10)

    os_disk_type    = optional(string, "Ephemeral")
    os_disk_size_gb = optional(number, 100)

    max_pods = optional(number, 110)

    # Optional scheduling controls
    node_labels = optional(map(string), {})
    node_taints = optional(list(string), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.user_node_pools) : can(regex("^[a-z0-9]{1,12}$", k))])
    error_message = "User node pool names must be 1-12 lowercase alphanumeric characters."
  }
}

# ===========================================================================
# Operations
# ===========================================================================

variable "enable_resource_lock" {
  description = "Apply a CanNotDelete lock on the cluster. Recommended for production to prevent accidental deletion."
  type        = bool
  default     = false
}

# ===========================================================================
# Tags
# ===========================================================================

variable "tags" {
  description = "Tags applied to all resources created by this module."
  type        = map(string)
  default     = {}
}
