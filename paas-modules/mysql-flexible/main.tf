# Reusable PaaS MySQL Flexible Server module with private networking,
# HA, geo-redundant backup, managed identity/CMK and databases.

resource "azurerm_mysql_flexible_server" "this" {
  for_each = var.mysql_flexible_servers

  name                         = each.value.name
  resource_group_name          = var.resource_groups[each.value.resource_group_key].name
  location                     = var.resource_groups[each.value.resource_group_key].location
  version                      = each.value.version
  administrator_login          = each.value.administrator_login
  administrator_password       = each.value.administrator_password
  sku_name                     = each.value.sku_name
  backup_retention_days        = each.value.backup_retention_days
  geo_redundant_backup_enabled = each.value.geo_redundant_backup_enabled
  public_network_access        = each.value.public_network_access
  delegated_subnet_id          = each.value.delegated_subnet_id
  private_dns_zone_id          = each.value.private_dns_zone_id
  zone                         = each.value.zone

  storage {
    size_gb           = each.value.storage_size_gb
    auto_grow_enabled = each.value.storage_auto_grow_enabled
    iops              = each.value.storage_iops
  }

  dynamic "high_availability" {
    for_each = each.value.high_availability == null ? [] : [each.value.high_availability]
    content {
      mode                      = high_availability.value.mode
      standby_availability_zone = high_availability.value.standby_availability_zone
    }
  }

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.type == "UserAssigned" ? identity.value.identity_ids : null
    }
  }

  dynamic "customer_managed_key" {
    for_each = each.value.customer_managed_key == null ? [] : [each.value.customer_managed_key]
    content {
      key_vault_key_id                     = customer_managed_key.value.key_vault_key_id
      primary_user_assigned_identity_id    = customer_managed_key.value.primary_user_assigned_identity_id
      geo_backup_key_vault_key_id          = customer_managed_key.value.geo_backup_key_vault_key_id
      geo_backup_user_assigned_identity_id = customer_managed_key.value.geo_backup_user_assigned_identity_id
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = can(regex("^[a-z0-9-]{3,63}$", each.value.name))
      error_message = "MySQL server name must be 3-63 chars, lowercase alphanumeric and hyphens only."
    }
    precondition {
      condition     = contains(["5.7", "8.0.21", "8.0.36"], each.value.version)
      error_message = "MySQL version must be 5.7, 8.0.21 or 8.0.36."
    }
    precondition {
      condition     = each.value.storage_size_gb >= 20 && each.value.storage_size_gb <= 16384
      error_message = "storage_size_gb must be between 20 and 16384."
    }
    precondition {
      condition     = each.value.backup_retention_days >= 1 && each.value.backup_retention_days <= 35
      error_message = "backup_retention_days must be between 1 and 35."
    }
    precondition {
      condition     = contains(["Enabled", "Disabled"], each.value.public_network_access)
      error_message = "public_network_access must be Enabled or Disabled."
    }
    precondition {
      condition     = each.value.public_network_access == "Enabled" || (each.value.delegated_subnet_id != null && each.value.private_dns_zone_id != null)
      error_message = "Private MySQL access requires delegated_subnet_id and private_dns_zone_id."
    }
    precondition {
      condition     = each.value.high_availability == null || contains(["ZoneRedundant", "SameZone"], each.value.high_availability.mode)
      error_message = "high_availability mode must be ZoneRedundant or SameZone."
    }
    precondition {
      condition     = each.value.customer_managed_key == null || each.value.identity != null
      error_message = "customer_managed_key requires a managed identity."
    }
  }
}

resource "azurerm_mysql_flexible_database" "this" {
  for_each = var.mysql_databases

  name                = each.value.name
  resource_group_name = var.resource_groups[var.mysql_flexible_servers[each.value.server_key].resource_group_key].name
  server_name         = azurerm_mysql_flexible_server.this[each.value.server_key].name
  charset             = each.value.charset
  collation           = each.value.collation

  lifecycle {
    precondition {
      condition     = contains(keys(var.mysql_flexible_servers), each.value.server_key)
      error_message = "server_key '${each.value.server_key}' does not exist."
    }
  }
}
