variable "api_management_services" {
  description = "Map of API Management service key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    publisher_name                = string
    publisher_email               = string
    sku_name                      = string
    min_api_version               = optional(string, null)
    public_network_access_enabled = optional(bool, false)
    virtual_network_type          = optional(string, "None")
    zones                         = optional(list(string), [])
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
