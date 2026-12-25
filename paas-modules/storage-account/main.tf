# Reusable PaaS Storage Account module: private-only posture, TLS 1.2,
# Entra ID/CMK support, soft delete/versioning, containers, file shares,
# and lifecycle management policies.

resource "azurerm_storage_account" "this" {
  for_each = var.storage_accounts

  name                              = each.value.name
  resource_group_name               = var.resource_groups[each.value.resource_group_key].name
  location                          = var.resource_groups[each.value.resource_group_key].location
  account_tier                      = each.value.account_tier
  account_replication_type          = each.value.account_replication_type
  account_kind                      = each.value.account_kind
  access_tier                       = each.value.access_tier
  min_tls_version                   = each.value.min_tls_version
  public_network_access             = each.value.public_network_access
  shared_access_key_enabled         = each.value.shared_access_key_enabled
  allow_nested_items_to_be_public   = each.value.allow_nested_items_to_be_public
  is_hns_enabled                    = each.value.is_hns_enabled
  default_to_oauth_authentication   = each.value.default_to_oauth_authentication
  local_user_enabled                = each.value.local_user_enabled
  infrastructure_encryption_enabled = each.value.infrastructure_encryption_enabled

  blob_properties {
    versioning_enabled            = each.value.versioning_enabled
    change_feed_enabled           = each.value.change_feed_enabled
    change_feed_retention_in_days = each.value.change_feed_enabled ? each.value.change_feed_retention_in_days : null

    delete_retention_policy {
      days = each.value.blob_delete_retention_days
    }
    container_delete_retention_policy {
      days = each.value.container_delete_retention_days
    }
  }

  dynamic "network_rules" {
    for_each = each.value.network_rules == null ? [] : [each.value.network_rules]
    content {
      default_action             = network_rules.value.default_action
      bypass                     = network_rules.value.bypass
      ip_rules                   = network_rules.value.ip_rules
      virtual_network_subnet_ids = network_rules.value.virtual_network_subnet_ids
    }
  }

  dynamic "customer_managed_key" {
    for_each = each.value.customer_managed_key == null ? [] : [each.value.customer_managed_key]
    content {
      key_vault_key_id          = customer_managed_key.value.key_vault_key_id
      user_assigned_identity_id = customer_managed_key.value.user_assigned_identity_id
    }
  }

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.type == "UserAssigned" ? identity.value.identity_ids : null
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z0-9]{3,24}$", each.value.name))
      error_message = "Storage account name must be 3-24 chars, lowercase alphanumeric only."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = each.value.public_network_access == "Disabled"
      error_message = "public_network_access must be Disabled (private-access-only posture)."
    }
    precondition {
      condition     = each.value.min_tls_version == "TLS1_2"
      error_message = "min_tls_version must be TLS1_2."
    }
    precondition {
      condition     = each.value.blob_delete_retention_days >= 1 && each.value.blob_delete_retention_days <= 365
      error_message = "blob_delete_retention_days must be between 1 and 365."
    }
    precondition {
      condition     = !each.value.change_feed_enabled || (each.value.change_feed_retention_in_days != null && each.value.change_feed_retention_in_days >= 1 && each.value.change_feed_retention_in_days <= 146000)
      error_message = "change_feed_retention_in_days is required when change_feed_enabled is true."
    }
    precondition {
      condition     = each.value.customer_managed_key == null || each.value.identity != null
      error_message = "customer_managed_key requires a managed identity."
    }
  }
}

resource "azurerm_storage_container" "this" {
  for_each = var.storage_containers

  name                  = each.value.name
  storage_account_id    = azurerm_storage_account.this[each.value.storage_account_key].id
  container_access_type = each.value.container_access_type

  lifecycle {
    precondition {
      condition     = contains(keys(var.storage_accounts), each.value.storage_account_key)
      error_message = "storage_account_key '${each.value.storage_account_key}' does not exist."
    }
    precondition {
      condition     = each.value.container_access_type == "private"
      error_message = "container_access_type must be private (no public blob access)."
    }
  }
}

resource "azurerm_storage_share" "this" {
  for_each = var.storage_file_shares

  name               = each.value.name
  storage_account_id = azurerm_storage_account.this[each.value.storage_account_key].id
  quota              = each.value.quota
  access_tier        = each.value.access_tier

  lifecycle {
    precondition {
      condition     = contains(keys(var.storage_accounts), each.value.storage_account_key)
      error_message = "storage_account_key '${each.value.storage_account_key}' does not exist."
    }
    precondition {
      condition     = each.value.quota >= 1 && each.value.quota <= 102400
      error_message = "file share quota must be between 1 and 102400 GB."
    }
  }
}

resource "azurerm_storage_management_policy" "this" {
  for_each = var.storage_management_policies

  storage_account_id = azurerm_storage_account.this[each.value.storage_account_key].id

  dynamic "rule" {
    for_each = each.value.rules
    content {
      name    = rule.value.name
      enabled = rule.value.enabled

      filters {
        prefix_match = rule.value.filters.prefix_match
        blob_types   = rule.value.filters.blob_types
      }

      actions {
        base_blob {
          tier_to_cool_after_days_since_modification_greater_than    = rule.value.actions.base_blob.tier_to_cool_after_days_since_modification_greater_than
          tier_to_archive_after_days_since_modification_greater_than = rule.value.actions.base_blob.tier_to_archive_after_days_since_modification_greater_than
          delete_after_days_since_modification_greater_than          = rule.value.actions.base_blob.delete_after_days_since_modification_greater_than
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = contains(keys(var.storage_accounts), each.value.storage_account_key)
      error_message = "storage_account_key '${each.value.storage_account_key}' does not exist."
    }
    precondition {
      condition     = length(each.value.rules) > 0
      error_message = "At least one lifecycle rule is required."
    }
  }
}
