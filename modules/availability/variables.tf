# ============================================================
# AVAILABILITY MODULE — INPUT VARIABLES
# ============================================================

variable "proximity_placement_groups" {
  description = "Map of PPG key -> { name, resource_group_key, allowed_vm_sizes, zone }."
  type = map(object({
    name               = string
    resource_group_key = string
    allowed_vm_sizes   = optional(list(string), [])
    zone               = optional(string, null)
  }))
  default = {}
}

variable "availability_sets" {
  description = "Map of availability set key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    platform_update_domain_count  = optional(number, 5)
    platform_fault_domain_count   = optional(number, 3)
    proximity_placement_group_key = optional(string, null)
    managed                       = optional(bool, true)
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
