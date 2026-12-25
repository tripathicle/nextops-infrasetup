variable "mssql_servers" {
  description = "Map of Azure SQL logical server key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    version                       = string
    administrator_login           = optional(string, null)
    administrator_password        = optional(string, null)
    minimum_tls_version           = optional(string, "1.2")
    public_network_access_enabled = optional(bool, false)
    connection_policy             = optional(string, "Default")
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    azuread_administrator = optional(object({
      login_username              = string
      object_id                   = string
      tenant_id                   = optional(string, null)
      azuread_authentication_only = optional(bool, false)
    }), null)
  }))
  default = {}
}

variable "mssql_databases" {
  description = "Map of Azure SQL database key -> configuration."
  type = map(object({
    name                        = string
    server_key                  = string
    sku_name                    = optional(string, "Basic")
    max_size_gb                 = optional(number, 2)
    min_capacity                = optional(number, null)
    auto_pause_delay_in_minutes = optional(number, null)
    zone_redundant              = optional(bool, false)
    geo_backup_enabled          = optional(bool, true)
    storage_account_type        = optional(string, "Local")
    read_scale                  = optional(bool, false)
    elastic_pool_key            = optional(string, null)
    short_term_retention_policy = optional(object({
      retention_days           = number
      backup_interval_in_hours = optional(number, 12)
    }), null)
    long_term_retention_policy = optional(object({
      weekly_retention  = optional(string, null)
      monthly_retention = optional(string, null)
      yearly_retention  = optional(string, null)
      week_of_year      = optional(number, null)
    }), null)
  }))
  default = {}
}

variable "mssql_elastic_pools" {
  description = "Map of Azure SQL elastic pool key -> configuration."
  type = map(object({
    name           = string
    server_key     = string
    sku_name       = string
    tier           = string
    capacity       = number
    min_capacity   = number
    max_capacity   = number
    max_size_gb    = optional(number, 50)
    zone_redundant = optional(bool, false)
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
