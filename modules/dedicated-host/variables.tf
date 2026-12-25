# ============================================================
# DEDICATED HOST MODULE — INPUT VARIABLES
# ============================================================

variable "dedicated_host_groups" {
  description = "Map of host group key -> configuration including hosts."
  type = map(object({
    name                        = string
    resource_group_key          = string
    platform_fault_domain_count = optional(number, 2)
    automatic_placement_enabled = optional(bool, false)
    zone                        = optional(string, null)
    hosts = optional(list(object({
      name                    = string
      sku_name                = string
      platform_fault_domain   = number
      auto_replace_on_failure = optional(bool, true)
      license_type            = optional(string, null)
    })), [])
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
