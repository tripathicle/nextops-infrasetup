variable "site_recovery_fabrics" {
  description = "Map of ASR fabric key -> configuration. Requires an existing Recovery Services Vault."
  type = map(object({
    name                = string
    resource_group_key  = string
    recovery_vault_name = string
    location            = string
  }))
  default = {}
}

variable "site_recovery_replication_policies" {
  description = "Map of ASR replication policy key -> configuration."
  type = map(object({
    name                                                 = string
    resource_group_key                                   = string
    recovery_vault_name                                  = string
    recovery_point_retention_in_minutes                  = number
    application_consistent_snapshot_frequency_in_minutes = number
  }))
  default = {}
}

variable "site_recovery_protection_containers" {
  description = "Map of ASR protection container key -> configuration."
  type = map(object({
    name                = string
    resource_group_key  = string
    recovery_vault_name = string
    fabric_key          = string
  }))
  default = {}
}

variable "site_recovery_container_mappings" {
  description = "Map of ASR container mapping key -> configuration."
  type = map(object({
    name                   = string
    resource_group_key     = string
    recovery_vault_name    = string
    source_fabric_key      = string
    source_container_key   = string
    target_container_key   = string
    replication_policy_key = string
  }))
  default = {}
}

variable "mssql_failover_groups" {
  description = "Optional Azure SQL failover groups between existing servers."
  type = map(object({
    name                 = string
    server_id            = string
    partner_server_id    = string
    failover_policy_mode = optional(string, "Automatic")
    grace_minutes        = optional(number, 60)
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
