variable "cosmosdb_accounts" {
  description = "Map of Cosmos DB account key -> configuration."
  type = map(object({
    name                             = string
    resource_group_key               = string
    offer_type                       = optional(string, "Standard")
    kind                             = optional(string, "GlobalDocumentDB")
    free_tier_enabled                = optional(bool, false)
    public_network_access_enabled    = optional(bool, false)
    local_authentication_enabled     = optional(bool, false)
    automatic_failover_enabled       = optional(bool, false)
    multiple_write_locations_enabled = optional(bool, false)
    minimal_tls_version              = optional(string, "Tls12")
    analytical_storage_enabled       = optional(bool, false)
    consistency_level                = optional(string, "Session")
    max_interval_in_seconds          = optional(number, 5)
    max_staleness_prefix             = optional(number, 100)
    capabilities                     = optional(list(string), [])
    geo_locations = optional(list(object({
      location          = string
      failover_priority = number
      zone_redundant    = optional(bool, false)
    })), [])
    backup = optional(object({
      type                = string
      interval_in_minutes = optional(number, null)
      retention_in_hours  = optional(number, null)
      storage_redundancy  = optional(string, null)
      tier                = optional(string, null)
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "cosmosdb_sql_databases" {
  description = "Map of Cosmos DB SQL database key -> configuration."
  type = map(object({
    name        = string
    account_key = string
    throughput  = optional(number, 400)
  }))
  default = {}
}

variable "cosmosdb_sql_containers" {
  description = "Map of Cosmos DB SQL container key -> configuration."
  type = map(object({
    name                = string
    database_key        = string
    partition_key_paths = list(string)
    throughput          = optional(number, 400)
    default_ttl         = optional(number, null)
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
