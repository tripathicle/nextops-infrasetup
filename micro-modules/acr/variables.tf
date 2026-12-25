variable "container_registries" {
  description = "Map of Azure Container Registry key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    sku                           = optional(string, "Premium")
    admin_enabled                 = optional(bool, false)
    zone_redundancy_enabled       = optional(bool, false)
    data_endpoint_enabled         = optional(bool, false)
    export_policy_enabled         = optional(bool, false)
    public_network_access_enabled = optional(bool, false)
    network_rule_set = optional(object({
      default_action = optional(string, "Deny")
      ip_rule        = optional(list(object({ action = string, ip_rule = string })), [])
    }), null)
    georeplications = optional(list(object({
      location                        = string
      zone_redundancy_enabled         = optional(bool, false)
      global_endpoint_routing_enabled = optional(bool, true)
    })), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), { type = "SystemAssigned" })
    tags = optional(map(string), {})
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
