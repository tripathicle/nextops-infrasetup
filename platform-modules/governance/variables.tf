# ============================================================
# GOVERNANCE MODULE — INPUT VARIABLES
# ============================================================

variable "policy_definitions" {
  description = "Map of custom policy definition key -> configuration."
  type = map(object({
    name                = string
    display_name        = string
    policy_type         = optional(string, "Custom")
    mode                = optional(string, "All")
    description         = optional(string, null)
    management_group_id = optional(string, null)
    policy_rule         = string
    metadata            = optional(string, null)
    parameters          = optional(string, null)
  }))
  default = {}
}

variable "policy_assignments" {
  description = "Map of resource group policy assignment key -> configuration."
  type = map(object({
    name                  = string
    resource_group_key    = string
    policy_definition_key = optional(string, null)
    policy_definition_id  = optional(string, null)
    display_name          = optional(string, null)
    description           = optional(string, null)
    enforce               = optional(bool, true)
    location              = optional(string, null)
    metadata              = optional(string, null)
    parameters            = optional(string, null)
    not_scopes            = optional(list(string), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "resource_group_budgets" {
  description = "Map of budget key -> resource group consumption budget configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    amount             = number
    time_grain         = optional(string, "Monthly")
    start_date         = string
    end_date           = optional(string, null)
    notifications = list(object({
      enabled        = optional(bool, true)
      threshold      = number
      operator       = string
      threshold_type = optional(string, "Actual")
      contact_emails = optional(list(string), [])
      contact_groups = optional(list(string), [])
      contact_roles  = optional(list(string), [])
    }))
    filters = optional(object({
      dimensions = optional(list(object({
        name     = string
        operator = optional(string, "In")
        values   = list(string)
      })), [])
      tags = optional(list(object({
        name     = string
        operator = optional(string, "In")
        values   = list(string)
      })), [])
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

variable "policy_set_definitions" {
  description = "Map of custom policy initiative key -> configuration."
  type = map(object({
    name                = string
    display_name        = string
    policy_type         = optional(string, "Custom")
    description         = optional(string, null)
    management_group_id = optional(string, null)
    metadata            = optional(string, null)
    parameters          = optional(string, null)
    policy_definition_groups = optional(list(object({
      name         = string
      display_name = string
      category     = optional(string, null)
      description  = optional(string, null)
    })), [])
    policy_definition_references = list(object({
      reference_id          = string
      policy_definition_key = optional(string, null)
      policy_definition_id  = optional(string, null)
      parameter_values      = optional(string, null)
      policy_group_names    = optional(list(string), [])
    }))
  }))
  default = {}
}
