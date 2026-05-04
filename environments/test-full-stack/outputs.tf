output "cluster_name" {
  value = module.aks.cluster_name
}

output "cluster_fqdn" {
  description = "Private API server FQDN — only reachable from VNet / ExpressRoute."
  value       = module.aks.cluster_fqdn
}

output "oidc_issuer_url" {
  description = "Provide to operators configuring Workload Identity (Federated Credentials for app pods)."
  value       = module.aks.oidc_issuer_url
}

output "kubelet_identity_object_id" {
  description = "Provide to Cloud Team: assign AcrPull on ACR to this identity."
  value       = module.aks.kubelet_identity_object_id
}

output "acr_login_server" {
  description = "Image registry URL — set as imageRegistry in Helm values."
  value       = module.acr.login_server
}

output "network_profile" {
  description = "Resolved network configuration for reference."
  value       = module.aks.network_profile
}

output "post_provisioning_actions" {
  description = "Required manual steps after apply."
  value       = <<-EOT

    ============================================================
    POST-PROVISIONING CHECKLIST — Cloud Team Actions Required
    ============================================================

    1. ASSIGN AcrPull role:
       Registry:  ${module.acr.acr_id}
       Identity:  Kubelet Managed Identity
       Object ID: ${module.aks.kubelet_identity_object_id}

       az role assignment create \
         --assignee ${module.aks.kubelet_identity_object_id} \
         --role AcrPull \
         --scope ${module.acr.acr_id}

    2. VERIFY firewall rules are open:
       CloudBees Agent Pool → AKS Private API (443)
       CloudBees Agent Pool → ACR Private Endpoint (443)
       AKS Nodes → On-Prem ELK (agreed port)
       AKS Nodes → On-Prem Dynatrace (agreed port)

    3. PROCEED with Layer 3 operator deployment:
       Trigger k8s-ops-components pipeline for this cluster.

    ============================================================
  EOT
}
