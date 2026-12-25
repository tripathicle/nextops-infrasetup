variable "mysql_flexible_servers" {
  description = "Map of PaaS MySQL Flexible Server key -> configuration."
  type = map(object({
    name                         = string
    resource_group_key           = string
    version                      = string
    administrator_login          = string
    administrator_password       = string
    sku_name                     = string
    storage_size_gb              = optional(number, 20)
    storage_auto_grow_enabled    = optional(bool, true)
    storage_iops                 = optional(number, 360)
    backup_retention_days        = optional(number, 7)
    geo_redundant_backup_enabled = optional(bool, false)
    public_network_access        = optional(string, "Disabled")
    delegated_subnet_id          = optional(string, null)
    private_dns_zone_id          = optional(string, null)
    zone                         = optional(string, null)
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

variable "mysql_databases" {
  description = "Map of MySQL database key -> configuration."
  type = map(object({
    name       = string
    server_key = string
    charset    = optional(string, "utf8mb4")
    collation  = optional(string, "utf8mb4_unicode_ci")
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
