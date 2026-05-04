# ===========================================================================
# Environment: prod-full-stack
#
# Three availability zones. Production node sizing with headroom.
# Resource lock enabled — must be removed before any destroy operation.
# Apply and destroy ALWAYS require manual approval in CloudBees pipeline.
# Pipeline blocks destroy entirely — raise a platform incident for that.
# ===========================================================================

module "acr" {
  source = "../../modules/acr"

  acr_name            = local.acr_name
  resource_group_name = var.resource_group_name
  environment         = var.environment

  private_endpoint = {
    subnet_id   = var.private_endpoint_subnet_id
    dns_zone_id = var.acr_private_dns_zone_id
  }

  retention_days = 90  # Longer retention for prod — compliance / rollback

  tags = local.common_tags
}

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

  availability_zones = local.availability_zones

  # System pool — 3 nodes (1 per AZ), larger SKU for prod system overhead
  system_node_pool = {
    vm_size             = "Standard_D8s_v3"
    node_count          = 3
    os_disk_type        = "Ephemeral"
    os_disk_size_gb     = 200
    enable_auto_scaling = false
    max_pods            = 110
  }

  # User pool — 6 nodes (2 per AZ) for HA workload distribution
  user_node_pools = {
    "workload" = {
      vm_size             = "Standard_D16s_v3"
      node_count          = 6
      os_disk_type        = "Ephemeral"
      os_disk_size_gb     = 200
      enable_auto_scaling = false
      max_pods            = 110
      node_labels = {
        "workload-type" = "general"
        "tier"          = "production"
      }
    }
  }

  admin_group_object_ids = var.admin_group_object_ids

  # Lock enabled on prod — must be removed via pipeline before destroy
  enable_resource_lock = true

  tags = local.common_tags
}
