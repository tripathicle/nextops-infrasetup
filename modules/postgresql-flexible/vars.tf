# ============================================================
# POSTGRESQL FLEXIBLE SERVER MODULE — INPUT VARIABLES
# ============================================================

variable "postgresql_flexible_servers" {
  description = "Map of PostgreSQL Flexible Server key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    version                       = string
    administrator_login           = string
    administrator_password        = string
    sku_name                      = string
    storage_mb                    = number
    backup_retention_days         = optional(number, 7)
    geo_redundant_backup_enabled  = optional(bool, false)
    public_network_access_enabled = optional(bool, true)
    zone                          = optional(string, null)
  }))

  validation {
    condition     = length(var.postgresql_flexible_servers) > 0
    error_message = "At least one PostgreSQL Flexible Server must be defined."
  }

  validation {
    condition = alltrue([
      for key, srv in var.postgresql_flexible_servers :
      length(trimspace(srv.name)) > 0
    ])
    error_message = "Every PostgreSQL server must define a non-empty name."
  }

  validation {
    condition = alltrue([
      for key, srv in var.postgresql_flexible_servers :
      can(regex("^[a-z0-9-]{3,63}$", srv.name))
    ])
    error_message = "PostgreSQL server name must be 3-63 chars, lowercase alphanumeric and hyphens only."
  }

  validation {
    condition = alltrue([
      for key, srv in var.postgresql_flexible_servers :
      contains(["11", "12", "13", "14", "15", "16", "17", "18"], srv.version)
    ])
    error_message = "PostgreSQL version must be 11-18."
  }

  validation {
    condition = alltrue([
      for key, srv in var.postgresql_flexible_servers :
      contains([
        "B_Standard_B1ms",
        "B_Standard_B2s",
        "B_Standard_B2ms",
        "GP_Standard_D2s_v3",
        "GP_Standard_D4s_v3",
        "GP_Standard_D8s_v3",
        "MO_Standard_E2s_v3",
        "MO_Standard_E4s_v3",
      ], srv.sku_name)
    ])
    error_message = "sku_name must be a valid Flexible Server SKU."
  }

  validation {
    condition = alltrue([
      for key, srv in var.postgresql_flexible_servers :
      srv.storage_mb >= 32768 && srv.storage_mb <= 16777216
    ])
    error_message = "storage_mb must be between 32768 and 16777216."
  }

  validation {
    condition = alltrue([
      for key, srv in var.postgresql_flexible_servers :
      srv.backup_retention_days >= 7 && srv.backup_retention_days <= 35
    ])
    error_message = "backup_retention_days must be between 7 and 35."
  }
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

  validation {
    condition = alltrue([
      for key, db in var.postgresql_databases :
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

variable "prevent_destroy" {
  description = "Prevent database destroy."
  type        = bool
  default     = true
}