output "acr_id" {
  description = "Resource ID of the Azure Container Registry."
  value       = azurerm_container_registry.this.id
}

output "acr_name" {
  description = "Name of the Azure Container Registry."
  value       = azurerm_container_registry.this.name
}

output "login_server" {
  description = "ACR login server FQDN (e.g. myacr.azurecr.io). Use in Helm values as the image registry."
  value       = azurerm_container_registry.this.login_server
}

output "private_endpoint_id" {
  description = "Resource ID of the ACR Private Endpoint."
  value       = azurerm_private_endpoint.acr.id
}

output "private_ip_address" {
  description = "Private IP address of the ACR within the VNet. Resolves via Private DNS Zone."
  value       = azurerm_private_endpoint.acr.private_service_connection[0].private_ip_address
}
