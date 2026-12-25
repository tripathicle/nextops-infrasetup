# Reusable Azure SQL module: logical servers, databases, elastic pools.
# Server public access defaults disabled; TLS 1.2 and backup retention enforced.

resource "azurerm_mssql_server" "this" {
  for_each = var.mssql_servers

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  version                       = each.value.version
  administrator_login           = each.value.administrator_login
  administrator_login_password  = each.value.administrator_password
  minimum_tls_version           = each.value.minimum_tls_version
  public_network_access_enabled = each.value.public_network_access_enabled
  connection_policy             = each.value.connection_policy

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.type == "UserAssigned" ? identity.value.identity_ids : null
    }
  }

  dynamic "azuread_administrator" {
    for_each = each.value.azuread_administrator == null ? [] : [each.value.azuread_administrator]
    content {
      login_username              = azuread_administrator.value.login_username
      object_id                   = azuread_administrator.value.object_id
      tenant_id                   = azuread_administrator.value.tenant_id
      azuread_authentication_only = azuread_administrator.value.azuread_authentication_only
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = each.value.minimum_tls_version == "1.2"
      error_message = "minimum_tls_version must be 1.2."
    }
    precondition {
      condition     = each.value.public_network_access_enabled == false
      error_message = "public_network_access_enabled must be false (private access only)."
    }
    precondition {
      condition     = each.value.azuread_administrator != null || (each.value.administrator_login != null && each.value.administrator_password != null)
      error_message = "Configure either azuread_administrator or administrator_login/administrator_password."
    }
  }
}

resource "azurerm_mssql_elasticpool" "this" {
  for_each = var.mssql_elastic_pools

  name                = each.value.name
  resource_group_name = var.resource_groups[var.mssql_servers[each.value.server_key].resource_group_key].name
  location            = var.resource_groups[var.mssql_servers[each.value.server_key].resource_group_key].location
  server_name         = azurerm_mssql_server.this[each.value.server_key].name
  max_size_gb         = each.value.max_size_gb
  zone_redundant      = each.value.zone_redundant

  sku {
    name     = each.value.sku_name
    tier     = each.value.tier
    capacity = each.value.capacity
  }

  per_database_settings {
    min_capacity = each.value.min_capacity
    max_capacity = each.value.max_capacity
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.mssql_servers), each.value.server_key)
      error_message = "server_key '${each.value.server_key}' does not exist."
    }
    precondition {
      condition     = each.value.max_capacity >= each.value.min_capacity
      error_message = "elastic pool max_capacity must be >= min_capacity."
    }
  }
}

resource "azurerm_mssql_database" "this" {
  for_each = var.mssql_databases

  name                        = each.value.name
  server_id                   = azurerm_mssql_server.this[each.value.server_key].id
  sku_name                    = each.value.sku_name
  max_size_gb                 = each.value.max_size_gb
  min_capacity                = each.value.min_capacity
  auto_pause_delay_in_minutes = each.value.auto_pause_delay_in_minutes
  zone_redundant              = each.value.zone_redundant
  geo_backup_enabled          = each.value.geo_backup_enabled
  storage_account_type        = each.value.storage_account_type
  read_scale                  = each.value.read_scale
  elastic_pool_id             = each.value.elastic_pool_key != null ? azurerm_mssql_elasticpool.this[each.value.elastic_pool_key].id : null

  dynamic "short_term_retention_policy" {
    for_each = each.value.short_term_retention_policy == null ? [] : [each.value.short_term_retention_policy]
    content {
      retention_days           = short_term_retention_policy.value.retention_days
      backup_interval_in_hours = short_term_retention_policy.value.backup_interval_in_hours
    }
  }

  dynamic "long_term_retention_policy" {
    for_each = each.value.long_term_retention_policy == null ? [] : [each.value.long_term_retention_policy]
    content {
      weekly_retention  = long_term_retention_policy.value.weekly_retention
      monthly_retention = long_term_retention_policy.value.monthly_retention
      yearly_retention  = long_term_retention_policy.value.yearly_retention
      week_of_year      = long_term_retention_policy.value.week_of_year
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.mssql_servers), each.value.server_key)
      error_message = "server_key '${each.value.server_key}' does not exist."
    }
    precondition {
      condition     = each.value.elastic_pool_key == null || contains(keys(var.mssql_elastic_pools), each.value.elastic_pool_key)
      error_message = "elastic_pool_key must reference an entry in mssql_elastic_pools when set."
    }
    precondition {
      condition     = each.value.short_term_retention_policy == null || (each.value.short_term_retention_policy.retention_days >= 1 && each.value.short_term_retention_policy.retention_days <= 35)
      error_message = "short-term retention_days must be between 1 and 35."
    }
  }
}
