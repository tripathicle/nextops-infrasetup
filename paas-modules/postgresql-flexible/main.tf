# Reusable PaaS PostgreSQL Flexible Server module.
# Supports private networking, HA, geo-redundant backup, managed identity/CMK,
# service-native backups and server configuration parameters.

resource "azurerm_postgresql_flexible_server" "this" {
  for_each = var.postgresql_flexible_servers

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  version                       = each.value.version
  administrator_login           = each.value.administrator_login
  administrator_password        = each.value.administrator_password
  sku_name                      = each.value.sku_name
  storage_mb                    = each.value.storage_mb
  backup_retention_days         = each.value.backup_retention_days
  geo_redundant_backup_enabled  = each.value.geo_redundant_backup_enabled
  public_network_access_enabled = each.value.public_network_access_enabled
  delegated_subnet_id           = each.value.delegated_subnet_id
  private_dns_zone_id           = each.value.private_dns_zone_id
  zone                          = each.value.zone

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
      error_message = "PostgreSQL server name must be 3-63 chars, lowercase alphanumeric and hyphens only."
    }
    precondition {
      condition     = contains(["11", "12", "13", "14", "15", "16", "17", "18"], each.value.version)
      error_message = "PostgreSQL version must be 11-18."
    }
    precondition {
      condition     = each.value.storage_mb >= 32768 && each.value.storage_mb <= 16777216
      error_message = "storage_mb must be between 32768 and 16777216."
    }
    precondition {
      condition     = each.value.backup_retention_days >= 7 && each.value.backup_retention_days <= 35
      error_message = "backup_retention_days must be between 7 and 35."
    }
    precondition {
      condition     = each.value.public_network_access_enabled == false
      error_message = "public_network_access_enabled must be false (private access only)."
    }
    precondition {
      condition     = each.value.public_network_access_enabled || (each.value.delegated_subnet_id != null && each.value.private_dns_zone_id != null)
      error_message = "Private PostgreSQL access requires delegated_subnet_id and private_dns_zone_id."
    }
    precondition {
      condition     = each.value.high_availability == null || contains(["ZoneRedundant", "SameZone"], each.value.high_availability.mode)
      error_message = "high_availability mode must be ZoneRedundant or SameZone."
    }
    precondition {
      condition     = each.value.geo_redundant_backup_enabled == false || each.value.backup_retention_days >= 7
      error_message = "geo_redundant_backup_enabled requires backup_retention_days of at least 7."
    }
    precondition {
      condition     = each.value.customer_managed_key == null || each.value.identity != null
      error_message = "customer_managed_key requires a managed identity."
    }
  }
}

resource "azurerm_postgresql_flexible_server_database" "this" {
  for_each = var.postgresql_databases

  name      = each.value.name
  server_id = azurerm_postgresql_flexible_server.this[each.value.server_key].id
  charset   = each.value.charset
  collation = each.value.collation

  lifecycle {
    precondition {
      condition     = contains(keys(var.postgresql_flexible_servers), each.value.server_key)
      error_message = "server_key '${each.value.server_key}' does not exist."
    }
  }
}

resource "azurerm_postgresql_flexible_server_configuration" "this" {
  for_each = var.postgresql_configurations

  name      = each.value.name
  server_id = azurerm_postgresql_flexible_server.this[each.value.server_key].id
  value     = each.value.value

  lifecycle {
    precondition {
      condition     = contains(keys(var.postgresql_flexible_servers), each.value.server_key)
      error_message = "server_key '${each.value.server_key}' does not exist."
    }
  }
}
