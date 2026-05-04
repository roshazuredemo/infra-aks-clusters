# ===========================================================================
# Data sources — validate that referenced existing resources actually exist.
# Failures here surface at terraform plan, not at apply.
# ===========================================================================

# Confirms the resource group exists before attempting any provisioning.
data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

# Confirms the node subnet exists and captures its properties.
# Split the resource ID to extract the required name components.
data "azurerm_subnet" "nodes" {
  # Parse existing subnet ID: /subscriptions/{sub}/resourceGroups/{rg}/providers/Microsoft.Network/virtualNetworks/{vnet}/subnets/{subnet}
  name                 = element(split("/", var.network.node_subnet_id), length(split("/", var.network.node_subnet_id)) - 1)
  virtual_network_name = element(split("/", var.network.node_subnet_id), length(split("/", var.network.node_subnet_id)) - 3)
  resource_group_name  = element(split("/", var.network.node_subnet_id), index(split("/", var.network.node_subnet_id), "resourceGroups") + 1)
}
