variable "managed_redis_instances" {
  description = "Map of Azure Managed Redis instance key -> configuration (replaces retiring Azure Cache for Redis)."
  type = map(object({
    name                      = string
    resource_group_key        = string
    sku_name                  = string
    high_availability_enabled = optional(bool, false)
    public_network_access     = optional(string, "Disabled")
    default_database = optional(object({
      access_keys_authentication_enabled = optional(bool, false)
      client_protocol                    = optional(string, "Encrypted")
      clustering_policy                  = optional(string, "EnterpriseCluster")
      eviction_policy                    = optional(string, "NoEviction")
      geo_replication_group_name         = optional(string, null)
    }), {})
    customer_managed_key = optional(object({
      key_vault_key_id          = string
      user_assigned_identity_id = string
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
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
