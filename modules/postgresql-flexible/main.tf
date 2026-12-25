# ============================================================
# POSTGRESQL FLEXIBLE SERVER MODULE — AzureRM 5.16.0
# ============================================================
# Azure Database for PostgreSQL Flexible Server (PaaS).
# Azure manages patching, backups, HA.
#
# AzureRM 5.x notes:
#   - version: 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18
#   - sku_name: B_Standard_B1ms (burstable), GP_Standard_D2s_v3 (general),
#     MO_Standard_E2s_v3 (memory optimized)
#   - storage_mb: minimum 32768 (32 GB)
#   - backup_retention_days: 7-35
#   - public_network_access_enabled: true (dev) | false (prod with PE)
# ============================================================

resource "azurerm_postgresql_flexible_server" "this" {
  for_each = var.postgresql_flexible_servers

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location

  version = each.value.version

  administrator_login    = each.value.administrator_login
  administrator_password = each.value.administrator_password

  sku_name   = each.value.sku_name
  storage_mb = each.value.storage_mb

  backup_retention_days        = each.value.backup_retention_days
  geo_redundant_backup_enabled = each.value.geo_redundant_backup_enabled

  public_network_access_enabled = each.value.public_network_access_enabled

  zone = each.value.zone

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "PostgreSQL server name must not be empty."
    }

    precondition {
      condition     = can(regex("^[a-z0-9-]{3,63}$", each.value.name))
      error_message = "PostgreSQL server name must be 3-63 chars, lowercase alphanumeric and hyphens only."
    }

    precondition {
      condition     = contains(["11", "12", "13", "14", "15", "16", "17", "18"], each.value.version)
      error_message = "PostgreSQL version must be 11, 12, 13, 14, 15, 16, 17, or 18."
    }

    precondition {
      condition     = length(trimspace(each.value.administrator_login)) > 0
      error_message = "administrator_login must not be empty."
    }

    # Explicit null-safe check — NOT coalesce/try
    precondition {
      condition     = each.value.administrator_password != null && length(trimspace(each.value.administrator_password)) > 0
      error_message = "administrator_password must not be empty."
    }

    precondition {
      condition = contains([
        "B_Standard_B1ms",
        "B_Standard_B2s",
        "B_Standard_B2ms",
        "GP_Standard_D2s_v3",
        "GP_Standard_D4s_v3",
        "GP_Standard_D8s_v3",
        "MO_Standard_E2s_v3",
        "MO_Standard_E4s_v3",
      ], each.value.sku_name)
      error_message = "sku_name must be a valid Flexible Server SKU (B_Standard_B1ms, GP_Standard_D2s_v3, MO_Standard_E2s_v3, etc.)."
    }

    precondition {
      condition     = each.value.storage_mb >= 32768
      error_message = "storage_mb must be at least 32768 (32 GB)."
    }

    precondition {
      condition     = each.value.storage_mb <= 16777216
      error_message = "storage_mb must be at most 16777216 (16 TB)."
    }

    precondition {
      condition     = each.value.backup_retention_days >= 7 && each.value.backup_retention_days <= 35
      error_message = "backup_retention_days must be between 7 and 35."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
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
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Database name must not be empty."
    }

    precondition {
      condition     = contains(keys(var.postgresql_flexible_servers), each.value.server_key)
      error_message = "server_key '${each.value.server_key}' does not exist."
    }
  }
}