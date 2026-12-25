variable "postgresql_flexible_servers" {
  description = "Map of PaaS PostgreSQL Flexible Server key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    version                       = string
    administrator_login           = string
    administrator_password        = string
    sku_name                      = string
    storage_mb                    = optional(number, 32768)
    backup_retention_days         = optional(number, 7)
    geo_redundant_backup_enabled  = optional(bool, false)
    public_network_access_enabled = optional(bool, false)
    delegated_subnet_id           = optional(string, null)
    private_dns_zone_id           = optional(string, null)
    zone                          = optional(string, null)
    high_availability = optional(object({
      mode                      = string
      standby_availability_zone = optional(string, null)
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    customer_managed_key = optional(object({
      key_vault_key_id                     = string
      primary_user_assigned_identity_id    = string
      geo_backup_key_vault_key_id          = optional(string, null)
      geo_backup_user_assigned_identity_id = optional(string, null)
    }), null)
  }))
  default = {}
}

variable "postgresql_databases" {
  description = "Map of PostgreSQL database key -> configuration."
  type = map(object({
    name       = string
    server_key = string
    charset    = optional(string, "UTF8")
    collation  = optional(string, "en_US.utf8")
  }))
  default = {}
}

variable "postgresql_configurations" {
  description = "Map of PostgreSQL server configuration key -> { name, server_key, value }."
  type = map(object({
    name       = string
    server_key = string
    value      = string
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
