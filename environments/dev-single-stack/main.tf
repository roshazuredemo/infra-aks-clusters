# ===========================================================================
# Environment: dev-single-stack
#
# Single availability zone. Minimal node sizing. No resource lock.
# Designed for feature branch deployments and developer testing.
# Apply does not require manual approval — automated in pipeline.
# ===========================================================================

# ---------------------------------------------------------------------------
# ACR — Container Registry
# NOTE: Will migrate to infra-common once shared infra layer matures.
# Post-provisioning: Cloud Team must assign AcrPull to kubelet MI on this ACR.
# ---------------------------------------------------------------------------

module "acr" {
  source = "../../modules/acr"

  acr_name            = local.acr_name
  resource_group_name = var.resource_group_name
  environment         = var.environment

  private_endpoint = {
    subnet_id   = var.private_endpoint_subnet_id
    dns_zone_id = var.acr_private_dns_zone_id
  }

  retention_days = 14  # Shorter retention for dev — less storage cost

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# AKS Cluster
# ---------------------------------------------------------------------------

module "aks" {
  source = "../../modules/aks"

  cluster_name        = local.cluster_name
  resource_group_name = var.resource_group_name
  kubernetes_version  = var.kubernetes_version
  environment         = var.environment

  network = {
    node_subnet_id      = var.node_subnet_id
    private_dns_zone_id = var.aks_private_dns_zone_id
    service_cidr        = var.service_cidr
    dns_service_ip      = var.dns_service_ip
    pod_cidr            = var.pod_cidr
  }

  identity = {
    control_plane_id  = var.control_plane_identity_id
    kubelet_id        = var.kubelet_identity_id
    kubelet_client_id = var.kubelet_identity_client_id
    kubelet_object_id = var.kubelet_identity_object_id
  }

  # Single-stack: 1 AZ
  availability_zones = local.availability_zones

  # System pool — 2 nodes in 1 AZ, D4s_v3, ephemeral disk
  system_node_pool = {
    vm_size             = "Standard_D4s_v3"
    node_count          = 2
    os_disk_type        = "Ephemeral"
    os_disk_size_gb     = 100
    enable_auto_scaling = false
    max_pods            = 110
  }

  # User pool — general workloads
  user_node_pools = {
    "workload" = {
      vm_size             = "Standard_D4s_v3"
      node_count          = 2
      os_disk_type        = "Ephemeral"
      os_disk_size_gb     = 100
      enable_auto_scaling = false
      max_pods            = 110
      node_labels = {
        "workload-type" = "general"
      }
    }
  }

  admin_group_object_ids = var.admin_group_object_ids

  # No lock on dev — allow quick destroy/recreate
  enable_resource_lock = false

  tags = local.common_tags
}
