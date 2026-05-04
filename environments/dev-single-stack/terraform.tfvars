# ===========================================================================
# dev-single-stack — terraform.tfvars
#
# Non-sensitive defaults committed to source control.
# Sensitive resource IDs and identity values are stored as TFE variable sets
# and injected at pipeline runtime. Never commit real IDs here.
# ===========================================================================

location            = "newzealandnorth"
environment         = "dev"
resource_group_name = "rg-aks-dev-nzn"
kubernetes_version  = "1.30"

# Kubernetes networking — these CIDRs must not conflict with:
#   - VNet address space
#   - On-prem address space
#   - Other environment CIDRs
service_cidr   = "172.16.0.0/16"
dns_service_ip = "172.16.0.10"
pod_cidr       = "192.168.0.0/16"   # CNI Overlay — not routed to VNet

# Injected via TFE workspace variable set — do not add real IDs here
node_subnet_id             = "INJECT_VIA_TFE"
private_endpoint_subnet_id = "INJECT_VIA_TFE"
aks_private_dns_zone_id    = "INJECT_VIA_TFE"
acr_private_dns_zone_id    = "INJECT_VIA_TFE"

control_plane_identity_id  = "INJECT_VIA_TFE"
kubelet_identity_id        = "INJECT_VIA_TFE"
kubelet_identity_client_id = "INJECT_VIA_TFE"
kubelet_identity_object_id = "INJECT_VIA_TFE"

admin_group_object_ids = []

extra_tags = {
  cost-centre = "platform-engineering"
  project     = "aks-platform"
}
