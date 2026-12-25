variable "app_configuration_stores" {
  description = "Map of App Configuration store key -> configuration."
  type = map(object({
    name                       = string
    resource_group_key         = string
    sku                        = optional(string, "standard")
    local_auth_enabled         = optional(bool, false)
    public_network_access      = optional(string, "Disabled")
    purge_protection_enabled   = optional(bool, true)
    soft_delete_retention_days = optional(number, 7)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "app_configuration_keys" {
  description = "Map of App Configuration key -> configuration. Use vault_key_reference instead of storing secrets as plain values."
  type = map(object({
    configuration_store_key = string
    key                     = string
    value                   = optional(string, null)
    vault_key_reference     = optional(string, null)
    content_type            = optional(string, null)
    label                   = optional(string, null)
    locked                  = optional(bool, false)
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
