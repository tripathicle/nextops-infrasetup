# ============================================================
# MYSQL FLEXIBLE SERVER MODULE — AzureRM 5.16.0
# ============================================================
# Azure Database for MySQL Flexible Server (PaaS).
# Azure manages patching, backups, HA.
#
# AzureRM 5.x notes:
#   - version: 5.7 | 8.0.21
#   - sku_name: B_Standard_B1ms (burstable), GP_Standard_D2ds_v4 (general),
#     MO_Standard_E2ds_v4 (memory optimized)
#   - storage block: size_gb minimum 20 GB
#   - backup_retention_days: 1-35
#   - public_network_access (string): "Enabled" | "Disabled"
#     NOT public_network_access_enabled (bool) — deprecated in 5.x
# ============================================================

resource "azurerm_mysql_flexible_server" "this" {
  for_each = var.mysql_flexible_servers

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location

  version = each.value.version

  administrator_login    = each.value.administrator_login
  administrator_password = each.value.administrator_password

  sku_name = each.value.sku_name

  backup_retention_days        = each.value.backup_retention_days
  geo_redundant_backup_enabled = each.value.geo_redundant_backup_enabled

  public_network_access = each.value.public_network_access

  zone = each.value.zone

  storage {
    size_gb           = each.value.storage_size_gb
    auto_grow_enabled = each.value.storage_auto_grow_enabled
    iops              = each.value.storage_iops
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "MySQL server name must not be empty."
    }

    precondition {
      condition     = can(regex("^[a-z0-9-]{3,63}$", each.value.name))
      error_message = "MySQL server name must be 3-63 chars, lowercase alphanumeric and hyphens only."
    }

    precondition {
      condition     = contains(["5.7", "8.0.21"], each.value.version)
      error_message = "MySQL version must be '5.7' or '8.0.21'."
    }

    precondition {
      condition     = length(trimspace(each.value.administrator_login)) > 0
      error_message = "administrator_login must not be empty."
    }

    precondition {
      condition     = each.value.administrator_password != null && length(trimspace(each.value.administrator_password)) > 0
      error_message = "administrator_password must not be empty."
    }

    precondition {
      condition = contains([
        "B_Standard_B1ms",
        "B_Standard_B2s",
        "B_Standard_B2ms",
        "GP_Standard_D2ds_v4",
        "GP_Standard_D4ds_v4",
        "GP_Standard_D8ds_v4",
        "MO_Standard_E2ds_v4",
        "MO_Standard_E4ds_v4",
      ], each.value.sku_name)
      error_message = "sku_name must be a valid MySQL Flexible Server SKU."
    }

    precondition {
      condition     = each.value.storage_size_gb >= 20
      error_message = "storage_size_gb must be at least 20 GB."
    }

    precondition {
      condition     = each.value.storage_size_gb <= 16384
      error_message = "storage_size_gb must be at most 16384 GB."
    }

    precondition {
      condition     = each.value.backup_retention_days >= 1 && each.value.backup_retention_days <= 35
      error_message = "backup_retention_days must be between 1 and 35."
    }

    precondition {
      condition     = contains(["Enabled", "Disabled"], each.value.public_network_access)
      error_message = "public_network_access must be 'Enabled' or 'Disabled'."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_mysql_flexible_database" "this" {
  for_each = var.mysql_databases

  name                = each.value.name
  resource_group_name = var.resource_groups[var.mysql_flexible_servers[each.value.server_key].resource_group_key].name
  server_name         = azurerm_mysql_flexible_server.this[each.value.server_key].name

  charset   = each.value.charset
  collation = each.value.collation

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Database name must not be empty."
    }

    precondition {
      condition     = contains(keys(var.mysql_flexible_servers), each.value.server_key)
      error_message = "server_key '${each.value.server_key}' does not exist in mysql_flexible_servers."
    }
  }
}