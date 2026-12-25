# ============================================================
# DISK SNAPSHOT MODULE — INPUT VARIABLES
# ============================================================

variable "disk_snapshots" {
  description = "Map of snapshot key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    create_option                 = optional(string, "Copy")
    source_resource_id            = optional(string, null)
    source_uri                    = optional(string, null)
    storage_account_id            = optional(string, null)
    disk_size_gb                  = optional(number, null)
    incremental_enabled           = optional(bool, true)
    network_access_policy         = optional(string, "DenyAll")
    public_network_access_enabled = optional(bool, false)
    encryption_settings = optional(object({
      disk_encryption_key = object({
        secret_url      = string
        source_vault_id = string
      })
      key_encryption_key = optional(object({
        key_url         = string
        source_vault_id = string
      }), null)
    }), null)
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
