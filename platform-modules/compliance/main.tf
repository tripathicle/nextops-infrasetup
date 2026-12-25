# Shared compliance controls: reusable audit policy definitions,
# initiatives and resource-group assignments. Audit-oriented by default;
# deploying these resources does not certify regulatory compliance.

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

resource "azurerm_policy_set_definition" "this" {
  for_each = var.policy_set_definitions

  name         = each.value.name
  display_name = each.value.display_name
  policy_type  = each.value.policy_type
  description  = each.value.description
  metadata     = each.value.metadata
  parameters   = each.value.parameters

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
      error_message = "Each compliance initiative reference must specify exactly one of policy_definition_key or policy_definition_id."
    }
    precondition {
      condition = alltrue([
        for ref in each.value.policy_definition_references :
        ref.policy_definition_key == null || contains(keys(var.policy_definitions), ref.policy_definition_key)
      ])
      error_message = "Every compliance initiative policy_definition_key must exist in policy_definitions."
    }
    precondition {
      condition     = each.value.metadata == null || can(jsondecode(each.value.metadata))
      error_message = "compliance initiative metadata must be valid JSON when provided."
    }
    precondition {
      condition     = each.value.parameters == null || can(jsondecode(each.value.parameters))
      error_message = "compliance initiative parameters must be valid JSON when provided."
    }
  }
}

resource "azurerm_resource_group_policy_assignment" "this" {
  for_each = var.policy_assignments

  name                 = each.value.name
  resource_group_id    = var.resource_groups[each.value.resource_group_key].id
  policy_definition_id = each.value.policy_definition_key != null ? azurerm_policy_definition.this[each.value.policy_definition_key].id : each.value.policy_set_key != null ? azurerm_policy_set_definition.this[each.value.policy_set_key].id : each.value.policy_definition_id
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
      condition = (
        (each.value.policy_definition_key != null ? 1 : 0) +
        (each.value.policy_set_key != null ? 1 : 0) +
        (each.value.policy_definition_id != null ? 1 : 0)
      ) == 1
      error_message = "Exactly one of policy_definition_key, policy_set_key or policy_definition_id must be set."
    }
    precondition {
      condition     = each.value.policy_definition_key == null || contains(keys(var.policy_definitions), each.value.policy_definition_key)
      error_message = "policy_definition_key does not exist."
    }
    precondition {
      condition     = each.value.policy_set_key == null || contains(keys(var.policy_set_definitions), each.value.policy_set_key)
      error_message = "policy_set_key does not exist."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = each.value.identity == null || each.value.location != null
      error_message = "location must be set when assignment identity is configured."
    }
  }
}
