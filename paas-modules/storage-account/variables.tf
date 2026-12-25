variable "storage_accounts" {
  description = "Map of PaaS storage account key -> configuration."
  type = map(object({
    name                              = string
    resource_group_key                = string
    account_tier                      = optional(string, "Standard")
    account_replication_type          = optional(string, "LRS")
    account_kind                      = optional(string, "StorageV2")
    access_tier                       = optional(string, "Hot")
    min_tls_version                   = optional(string, "TLS1_2")
    public_network_access             = optional(string, "Disabled")
    shared_access_key_enabled         = optional(bool, false)
    allow_nested_items_to_be_public   = optional(bool, false)
    is_hns_enabled                    = optional(bool, false)
    default_to_oauth_authentication   = optional(bool, true)
    local_user_enabled                = optional(bool, false)
    versioning_enabled                = optional(bool, true)
    change_feed_enabled               = optional(bool, false)
    change_feed_retention_in_days     = optional(number, null)
    blob_delete_retention_days        = optional(number, 7)
    container_delete_retention_days   = optional(number, 7)
    infrastructure_encryption_enabled = optional(bool, false)
    network_rules = optional(object({
      default_action             = string
      bypass                     = optional(list(string), ["AzureServices"])
      ip_rules                   = optional(list(string), [])
      virtual_network_subnet_ids = optional(list(string), [])
    }), null)
    customer_managed_key = optional(object({
      key_vault_key_id          = string
      user_assigned_identity_id = string
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "storage_containers" {
  description = "Map of blob container key -> configuration."
  type = map(object({
    name                  = string
    storage_account_key   = string
    container_access_type = optional(string, "private")
  }))
  default = {}
}

variable "storage_file_shares" {
  description = "Map of Azure Files share key -> configuration."
  type = map(object({
    name                = string
    storage_account_key = string
    quota               = number
    access_tier         = optional(string, "TransactionOptimized")
  }))
  default = {}
}

variable "storage_management_policies" {
  description = "Map of storage lifecycle policy key -> configuration."
  type = map(object({
    storage_account_key = string
    rules = list(object({
      name    = string
      enabled = optional(bool, true)
      filters = object({
        prefix_match = optional(list(string), [])
        blob_types   = optional(list(string), ["blockBlob"])
      })
      actions = object({
        base_blob = object({
          tier_to_cool_after_days_since_modification_greater_than    = optional(number, null)
          tier_to_archive_after_days_since_modification_greater_than = optional(number, null)
          delete_after_days_since_modification_greater_than          = optional(number, null)
        })
      })
    }))
  }))
  default = {}
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}
