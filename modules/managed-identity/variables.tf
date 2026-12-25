# ============================================================
# MANAGED IDENTITY + RBAC MODULE — INPUT VARIABLES
# ============================================================

variable "identities" {
  description = "Map of identity key -> { name, resource_group_key }."
  type = map(object({
    name               = string
    resource_group_key = string
  }))
  default = {}
}

variable "role_assignments" {
  description = "Map of role assignment key -> least-privilege assignment configuration."
  type = map(object({
    scope                            = optional(string, null)
    resource_group_key               = optional(string, null)
    principal_id                     = optional(string, null)
    identity_key                     = optional(string, null)
    role_definition_name             = optional(string, null)
    role_definition_id               = optional(string, null)
    principal_type                   = optional(string, "ServicePrincipal")
    condition                        = optional(string, null)
    condition_version                = optional(string, null)
    description                      = optional(string, null)
    skip_service_principal_aad_check = optional(bool, false)
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, ra in var.role_assignments :
      (ra.scope != null) != (ra.resource_group_key != null) &&
      (ra.principal_id != null) != (ra.identity_key != null)
    ])
    error_message = "Each role assignment must specify exactly one of scope/resource_group_key and principal_id/identity_key."
  }

  validation {
    condition = alltrue([
      for key, ra in var.role_assignments :
      (ra.role_definition_name != null) != (ra.role_definition_id != null)
    ])
    error_message = "Each role assignment must specify exactly one of role_definition_name or role_definition_id."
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
