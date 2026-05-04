variable "acr_name" {
  description = "ACR name. Globally unique. Alphanumeric only, 5-50 chars. No hyphens."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]{5,50}$", var.acr_name))
    error_message = "ACR name must be 5-50 alphanumeric characters (no hyphens or underscores)."
  }
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "newzealandnorth"
}

variable "resource_group_name" {
  description = "Existing resource group name."
  type        = string
}

# ===========================================================================
# Private endpoint — existing subnet and DNS zone
# ===========================================================================

variable "private_endpoint" {
  description = "Private endpoint configuration. References existing infra provisioned by Cloud Team."
  type = object({
    subnet_id       = string
    dns_zone_id     = string
  })
}

# ===========================================================================
# ACR settings
# ===========================================================================

variable "retention_days" {
  description = "Number of days to retain untagged manifests. 0 = disabled. Requires Premium SKU."
  type        = number
  default     = 30

  validation {
    condition     = var.retention_days >= 0 && var.retention_days <= 365
    error_message = "retention_days must be between 0 and 365."
  }
}

variable "environment" {
  description = "Environment label used in tags."
  type        = string
}

variable "tags" {
  description = "Tags applied to all resources created by this module."
  type        = map(string)
  default     = {}
}
