terraform {
  required_version = ">= 1.9.0"

  required_providers {
    # Microsoft co-maintained provider — the only external dependency in this project.
    # Pinned to major version. Minor/patch updates applied via PR after testing in dev.
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

# ===========================================================================
# Provider configuration
#
# ARM_* credentials are injected as environment variables by CloudBees pipeline.
# Never hard-code credentials here.
#
# Variables set by CloudBees:
#   ARM_CLIENT_ID       — SPN Application ID
#   ARM_CLIENT_SECRET   — SPN Client Secret
#   ARM_SUBSCRIPTION_ID — Azure Subscription ID
#   ARM_TENANT_ID       — Entra ID Tenant ID
# ===========================================================================

provider "azurerm" {
  features {
    resource_group {
      # Prevent silent deletion of non-empty resource groups
      prevent_deletion_if_contains_resources = true
    }
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
  }
}
