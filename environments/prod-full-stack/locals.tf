locals {
  cluster_variant    = "full-stack"
  availability_zones = ["1", "2", "3"]

  cluster_name = "aks-${var.environment}-nzn-001"
  acr_name     = "acr${var.environment}nzn001"

  common_tags = merge(var.extra_tags, {
    environment     = var.environment
    cluster-variant = local.cluster_variant
    managed-by      = "terraform"
    pipeline        = "cloudbees"
    region          = var.location
    repository      = "infra-aks-clusters"
    terraform-root  = "environments/prod-full-stack"
  })
}
