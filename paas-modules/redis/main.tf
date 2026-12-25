# Reusable Azure Managed Redis module. Azure Cache for Redis is retiring;
# this module intentionally uses azurerm_managed_redis only.

resource "azurerm_managed_redis" "this" {
  for_each = var.managed_redis_instances

  name                      = each.value.name
  resource_group_name       = var.resource_groups[each.value.resource_group_key].name
  location                  = var.resource_groups[each.value.resource_group_key].location
  sku_name                  = each.value.sku_name
  high_availability_enabled = each.value.high_availability_enabled
  public_network_access     = each.value.public_network_access

  default_database {
    access_keys_authentication_enabled = each.value.default_database.access_keys_authentication_enabled
    client_protocol                    = each.value.default_database.client_protocol
    clustering_policy                  = each.value.default_database.clustering_policy
    eviction_policy                    = each.value.default_database.eviction_policy
    geo_replication_group_name         = each.value.default_database.geo_replication_group_name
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
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = can(regex("^(Balanced|ComputeOptimized|MemoryOptimized|FlashOptimized)_[A-Za-z0-9]+$", each.value.sku_name))
      error_message = "sku_name must be a valid Azure Managed Redis SKU such as Balanced_B0."
    }
    precondition {
      condition     = contains(["Enabled", "Disabled"], each.value.public_network_access)
      error_message = "public_network_access must be Enabled or Disabled."
    }
    precondition {
      condition     = each.value.public_network_access == "Enabled" || each.value.identity != null || each.value.customer_managed_key == null
      error_message = "customer_managed_key requires a managed identity."
    }
    precondition {
      condition     = each.value.default_database.access_keys_authentication_enabled == false
      error_message = "access_keys_authentication_enabled must be false; use Microsoft Entra ID authentication."
    }
  }
}
