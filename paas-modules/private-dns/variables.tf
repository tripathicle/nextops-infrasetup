variable "private_dns_zones" {
  description = "Map of Private DNS Zone key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
  }))
  default = {}
}

variable "private_dns_zone_vnet_links" {
  description = "Map of DNS zone VNet link key -> configuration."
  type = map(object({
    dns_zone_key         = string
    vnet_id              = string
    registration_enabled = optional(bool, false)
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
