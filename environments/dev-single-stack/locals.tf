# ===========================================================================
# Locals — computed values for this environment
#
# Naming convention:
#   AKS:  aks-{env}-nzn-{index}
#   ACR:  acr{env}nzn{index}       (no hyphens — ACR constraint)
#
# Single-stack: 1 availability zone, minimal node counts.
# ===========================================================================

locals {
  cluster_variant    = "single-stack"
  availability_zones = ["1"]

  cluster_name = "aks-${var.environment}-nzn-001"
  acr_name     = "acr${var.environment}nzn001"

  # Standard tag set — applied to all resources via module tags input
  common_tags = merge(var.extra_tags, {
    environment      = var.environment
    cluster-variant  = local.cluster_variant
    managed-by       = "terraform"
    pipeline         = "cloudbees"
    region           = var.location
    repository       = "infra-aks-clusters"
    terraform-root   = "environments/dev-single-stack"
  })
}
