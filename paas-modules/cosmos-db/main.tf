# Reusable Cosmos DB (SQL API) module: accounts, databases and containers.
# Multi-region/geo-redundancy are explicit per-account settings; public access
# and local auth default off.

resource "azurerm_cosmosdb_account" "this" {
  for_each = var.cosmosdb_accounts

  name                             = each.value.name
  resource_group_name              = var.resource_groups[each.value.resource_group_key].name
  location                         = var.resource_groups[each.value.resource_group_key].location
  offer_type                       = each.value.offer_type
  kind                             = each.value.kind
  free_tier_enabled                = each.value.free_tier_enabled
  public_network_access_enabled    = each.value.public_network_access_enabled
  local_authentication_enabled     = each.value.local_authentication_enabled
  automatic_failover_enabled       = each.value.automatic_failover_enabled
  multiple_write_locations_enabled = each.value.multiple_write_locations_enabled
  minimal_tls_version              = each.value.minimal_tls_version
  analytical_storage_enabled       = each.value.analytical_storage_enabled

  consistency_policy {
    consistency_level       = each.value.consistency_level
    max_interval_in_seconds = each.value.max_staleness_prefix != null ? each.value.max_interval_in_seconds : null
    max_staleness_prefix    = each.value.max_staleness_prefix
  }

  dynamic "geo_location" {
    for_each = length(each.value.geo_locations) > 0 ? each.value.geo_locations : [{
      location          = var.resource_groups[each.value.resource_group_key].location
      failover_priority = 0
      zone_redundant    = false
    }]
    content {
      location          = geo_location.value.location
      failover_priority = geo_location.value.failover_priority
      zone_redundant    = geo_location.value.zone_redundant
    }
  }

  dynamic "capabilities" {
    for_each = toset(each.value.capabilities)
    content {
      name = capability.value
    }
  }

  dynamic "backup" {
    for_each = each.value.backup == null ? [] : [each.value.backup]
    content {
      type                = backup.value.type
      interval_in_minutes = backup.value.interval_in_minutes
      retention_in_hours  = backup.value.retention_in_hours
      storage_redundancy  = backup.value.storage_redundancy
      tier                = backup.value.tier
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
      condition     = contains(["Session", "Strong", "BoundedStaleness", "Eventual", "ConsistentPrefix"], each.value.consistency_level)
      error_message = "consistency_level must be Session, Strong, BoundedStaleness, Eventual or ConsistentPrefix."
    }
    precondition {
      condition     = each.value.public_network_access_enabled == false
      error_message = "public_network_access_enabled must be false (private access only)."
    }
    precondition {
      condition     = each.value.local_authentication_enabled == false
      error_message = "local_authentication_enabled must be false (use Entra ID/RBAC)."
    }
    precondition {
      condition     = each.value.backup == null || contains(["Periodic", "Continuous"], each.value.backup.type)
      error_message = "backup.type must be Periodic or Continuous."
    }
  }
}

resource "azurerm_cosmosdb_sql_database" "this" {
  for_each = var.cosmosdb_sql_databases

  name                = each.value.name
  resource_group_name = var.resource_groups[var.cosmosdb_accounts[each.value.account_key].resource_group_key].name
  account_name        = azurerm_cosmosdb_account.this[each.value.account_key].name
  throughput          = each.value.throughput

  lifecycle {
    precondition {
      condition     = contains(keys(var.cosmosdb_accounts), each.value.account_key)
      error_message = "account_key '${each.value.account_key}' does not exist."
    }
  }
}

resource "azurerm_cosmosdb_sql_container" "this" {
  for_each = var.cosmosdb_sql_containers

  name                = each.value.name
  resource_group_name = var.resource_groups[var.cosmosdb_accounts[var.cosmosdb_sql_databases[each.value.database_key].account_key].resource_group_key].name
  account_name        = azurerm_cosmosdb_account.this[var.cosmosdb_sql_databases[each.value.database_key].account_key].name
  database_name       = azurerm_cosmosdb_sql_database.this[each.value.database_key].name
  partition_key_paths = each.value.partition_key_paths
  throughput          = each.value.throughput
  default_ttl         = each.value.default_ttl

  lifecycle {
    precondition {
      condition     = contains(keys(var.cosmosdb_sql_databases), each.value.database_key)
      error_message = "database_key '${each.value.database_key}' does not exist."
    }
    precondition {
      condition     = length(each.value.partition_key_paths) > 0
      error_message = "partition_key_paths must contain at least one path."
    }
  }
}
