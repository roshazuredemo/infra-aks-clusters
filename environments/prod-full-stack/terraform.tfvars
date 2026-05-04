location            = "newzealandnorth"
environment         = "prod"
resource_group_name = "rg-aks-prod-nzn"
kubernetes_version  = "1.30"

service_cidr   = "172.18.0.0/16"
dns_service_ip = "172.18.0.10"
pod_cidr       = "192.170.0.0/16"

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
  criticality = "production"
}
