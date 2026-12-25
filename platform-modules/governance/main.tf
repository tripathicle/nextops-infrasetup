# ============================================================
# GOVERNANCE MODULE — AzureRM 5.16.0
# ============================================================
# Custom Azure Policy definitions/assignments and resource group
# consumption budgets. FinOps and policy controls are opt-in.
# ============================================================

resource "azurerm_policy_definition" "this" {
  for_each = var.policy_definitions

  name                = each.value.name
  policy_type         = each.value.policy_type
  mode                = each.value.mode
  display_name        = each.value.display_name
  description         = each.value.description
  management_group_id = each.value.management_group_id
  policy_rule         = each.value.policy_rule
  metadata            = each.value.metadata
  parameters          = each.value.parameters

  lifecycle {
    precondition {
      condition     = contains(["BuiltIn", "Custom", "NotSpecified", "Static"], each.value.policy_type)
      error_message = "policy_type must be BuiltIn, Custom, NotSpecified or Static."
    }

    precondition {
      condition     = can(jsondecode(each.value.policy_rule))
      error_message = "policy_rule must be valid JSON."
    }

    precondition {
      condition     = each.value.metadata == null || can(jsondecode(each.value.metadata))
      error_message = "metadata must be valid JSON when provided."
    }

    precondition {
      condition     = each.value.parameters == null || can(jsondecode(each.value.parameters))
      error_message = "parameters must be valid JSON when provided."
    }
  }
}

resource "azurerm_resource_group_policy_assignment" "this" {
  for_each = var.policy_assignments

  name                 = each.value.name
  resource_group_id    = var.resource_groups[each.value.resource_group_key].id
  policy_definition_id = each.value.policy_definition_key != null ? azurerm_policy_definition.this[each.value.policy_definition_key].id : each.value.policy_definition_id
  display_name         = each.value.display_name
  description          = each.value.description
  enforce              = each.value.enforce
  location             = each.value.location
  metadata             = each.value.metadata
  parameters           = each.value.parameters
  not_scopes           = each.value.not_scopes

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.type == "UserAssigned" ? identity.value.identity_ids : null
    }
  }

  lifecycle {
    precondition {
      condition     = (each.value.policy_definition_key != null) != (each.value.policy_definition_id != null)
      error_message = "Exactly one of policy_definition_key or policy_definition_id must be set."
    }

    precondition {
      condition = each.value.identity == null || (
        contains(["SystemAssigned", "UserAssigned"], each.value.identity.type) &&
        (each.value.identity.type != "UserAssigned" || length(each.value.identity.identity_ids) > 0)
      )
      error_message = "Policy assignment identity type must be SystemAssigned or UserAssigned; identity_ids is required for UserAssigned."
    }

    precondition {
      condition     = each.value.policy_definition_key == null || contains(keys(var.policy_definitions), each.value.policy_definition_key)
      error_message = "policy_definition_key does not exist."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = each.value.identity == null || each.value.location != null
      error_message = "location must be set when policy assignment identity is configured."
    }

    precondition {
      condition     = each.value.metadata == null || can(jsondecode(each.value.metadata))
      error_message = "metadata must be valid JSON when provided."
    }

    precondition {
      condition     = each.value.parameters == null || can(jsondecode(each.value.parameters))
      error_message = "parameters must be valid JSON when provided."
    }
  }
}

resource "azurerm_consumption_budget_resource_group" "this" {
  for_each = var.resource_group_budgets

  name              = each.value.name
  resource_group_id = var.resource_groups[each.value.resource_group_key].id
  amount            = each.value.amount
  time_grain        = each.value.time_grain

  time_period {
    start_date = each.value.start_date
    end_date   = each.value.end_date
  }

  dynamic "filter" {
    for_each = each.value.filters == null ? [] : [each.value.filters]
    content {
      dynamic "dimension" {
        for_each = filter.value.dimensions
        content {
          name     = dimension.value.name
          operator = dimension.value.operator
          values   = dimension.value.values
        }
      }

      dynamic "tag" {
        for_each = filter.value.tags
        content {
          name     = tag.value.name
          operator = tag.value.operator
          values   = tag.value.values
        }
      }
    }
  }

  dynamic "notification" {
    for_each = each.value.notifications
    content {
      enabled        = notification.value.enabled
      threshold      = notification.value.threshold
      operator       = notification.value.operator
      threshold_type = notification.value.threshold_type
      contact_emails = notification.value.contact_emails
      contact_groups = notification.value.contact_groups
      contact_roles  = notification.value.contact_roles
    }
  }

  lifecycle {
    precondition {
      condition     = each.value.amount > 0
      error_message = "Budget amount must be greater than zero."
    }

    precondition {
      condition     = contains(["BillingAnnual", "BillingMonth", "BillingQuarter", "Annually", "Monthly", "Quarterly"], each.value.time_grain)
      error_message = "time_grain must be BillingAnnual, BillingMonth, BillingQuarter, Annually, Monthly or Quarterly."
    }

    precondition {
      condition     = can(regex("^\\d{4}-\\d{2}-01T", each.value.start_date))
      error_message = "Budget start_date must be the first day of a month in RFC3339 format."
    }

    precondition {
      condition     = length(each.value.notifications) > 0
      error_message = "At least one budget notification must be configured."
    }

    precondition {
      condition = alltrue([
        for n in each.value.notifications :
        n.threshold >= 0 && n.threshold <= 1000 &&
        contains(["EqualTo", "GreaterThan", "GreaterThanOrEqualTo"], n.operator) &&
        contains(["Actual", "Forecasted"], n.threshold_type) &&
        (length(n.contact_emails) > 0 || length(n.contact_groups) > 0 || length(n.contact_roles) > 0)
      ])
      error_message = "Each budget notification needs a 0-1000 threshold, valid operator/threshold_type, and at least one contact."
    }
  }
}

resource "azurerm_policy_set_definition" "this" {
  for_each = var.policy_set_definitions

  name         = each.value.name
  display_name = each.value.display_name
  policy_type  = each.value.policy_type
  description  = each.value.description
  metadata     = each.value.metadata
  parameters   = each.value.parameters

  dynamic "policy_definition_group" {
    for_each = each.value.policy_definition_groups
    content {
      name         = policy_definition_group.value.name
      display_name = policy_definition_group.value.display_name
      category     = policy_definition_group.value.category
      description  = policy_definition_group.value.description
    }
  }

  dynamic "policy_definition_reference" {
    for_each = each.value.policy_definition_references
    content {
      reference_id         = policy_definition_reference.value.reference_id
      policy_definition_id = policy_definition_reference.value.policy_definition_key != null ? azurerm_policy_definition.this[policy_definition_reference.value.policy_definition_key].id : policy_definition_reference.value.policy_definition_id
      parameter_values     = policy_definition_reference.value.parameter_values
      policy_group_names   = policy_definition_reference.value.policy_group_names
    }
  }

  lifecycle {
    precondition {
      condition = alltrue([
        for ref in each.value.policy_definition_references :
        (ref.policy_definition_key != null) != (ref.policy_definition_id != null)
      ])
      error_message = "Each policy set reference must specify exactly one of policy_definition_key or policy_definition_id."
    }
    precondition {
      condition = alltrue([
        for ref in each.value.policy_definition_references :
        ref.policy_definition_key == null || contains(keys(var.policy_definitions), ref.policy_definition_key)
      ])
      error_message = "Every policy_definition_key in a policy set must exist in policy_definitions."
    }
    precondition {
      condition     = each.value.parameters == null || can(jsondecode(each.value.parameters))
      error_message = "policy set parameters must be valid JSON when provided."
    }
    precondition {
      condition     = each.value.metadata == null || can(jsondecode(each.value.metadata))
      error_message = "policy set metadata must be valid JSON when provided."
    }
  }
}
