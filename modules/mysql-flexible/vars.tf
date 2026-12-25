# ============================================================
# MYSQL FLEXIBLE SERVER MODULE — INPUT VARIABLES
# ============================================================

variable "mysql_flexible_servers" {
  description = "Map of MySQL Flexible Server key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    version                       = string
    administrator_login           = string
    administrator_password        = string
    sku_name                      = string
    storage_size_gb               = number
    storage_auto_grow_enabled     = optional(bool, true)
    storage_iops                  = optional(number, 360)
    backup_retention_days         = optional(number, 7)
    geo_redundant_backup_enabled  = optional(bool, false)
    public_network_access         = optional(string, "Enabled")
    zone                          = optional(string, null)
  }))

  validation {
    condition     = length(var.mysql_flexible_servers) > 0
    error_message = "At least one MySQL Flexible Server must be defined."
  }

  validation {
    condition = alltrue([
      for key, srv in var.mysql_flexible_servers :
      length(trimspace(srv.name)) > 0
    ])
    error_message = "Every MySQL server must define a non-empty name."
  }

  validation {
    condition = alltrue([
      for key, srv in var.mysql_flexible_servers :
      can(regex("^[a-z0-9-]{3,63}$", srv.name))
    ])
    error_message = "MySQL server name must be 3-63 chars, lowercase alphanumeric and hyphens only."
  }

  validation {
    condition = alltrue([
      for key, srv in var.mysql_flexible_servers :
      contains(["5.7", "8.0.21"], srv.version)
    ])
    error_message = "MySQL version must be '5.7' or '8.0.21'."
  }

  validation {
    condition = alltrue([
      for key, srv in var.mysql_flexible_servers :
      contains([
        "B_Standard_B1ms",
        "B_Standard_B2s",
        "B_Standard_B2ms",
        "GP_Standard_D2ds_v4",
        "GP_Standard_D4ds_v4",
        "GP_Standard_D8ds_v4",
        "MO_Standard_E2ds_v4",
        "MO_Standard_E4ds_v4",
      ], srv.sku_name)
    ])
    error_message = "sku_name must be a valid MySQL Flexible Server SKU."
  }

  validation {
    condition = alltrue([
      for key, srv in var.mysql_flexible_servers :
      srv.storage_size_gb >= 20 && srv.storage_size_gb <= 16384
    ])
    error_message = "storage_size_gb must be between 20 and 16384 GB."
  }

  validation {
    condition = alltrue([
      for key, srv in var.mysql_flexible_servers :
      srv.backup_retention_days >= 1 && srv.backup_retention_days <= 35
    ])
    error_message = "backup_retention_days must be between 1 and 35."
  }

  validation {
    condition = alltrue([
      for key, srv in var.mysql_flexible_servers :
      contains(["Enabled", "Disabled"], srv.public_network_access)
    ])
    error_message = "public_network_access must be 'Enabled' or 'Disabled'."
  }
}

variable "mysql_databases" {
  description = "Map of MySQL database key -> configuration."
  type = map(object({
    name       = string
    server_key = string
    charset    = optional(string, "utf8")
    collation  = optional(string, "utf8_unicode_ci")
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, db in var.mysql_databases :
      length(trimspace(db.name)) > 0
    ])
    error_message = "Every database must define a non-empty name."
  }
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