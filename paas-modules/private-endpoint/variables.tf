variable "private_endpoints" {
  description = "Map of Private Endpoint key -> configuration. IDs are resolved at the environment root."
  type = map(object({
    name                           = string
    resource_group_key             = string
    subnet_id                      = string
    private_connection_resource_id = string
    subresource_names              = list(string)
    is_manual_connection           = optional(bool, false)
    dns_zone_group_name            = optional(string, "default-dns-zone-group")
    private_dns_zone_ids           = optional(list(string), [])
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
