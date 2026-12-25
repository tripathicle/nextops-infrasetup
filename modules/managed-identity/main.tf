# ============================================================
# MANAGED IDENTITY + RBAC MODULE — AzureRM 5.16.0
# ============================================================
# User-assigned identities and least-privilege role assignments.
# Broad built-in roles (Owner/Contributor/User Access Admin) are
# rejected by precondition.
# ============================================================

locals {
  role_assignments = {
    for key, ra in var.role_assignments : key => {
      scope                            = ra.resource_group_key != null ? var.resource_groups[ra.resource_group_key].id : ra.scope
      role_definition_id               = ra.role_definition_id
      role_definition_name             = ra.role_definition_name
      principal_id                     = ra.identity_key != null ? azurerm_user_assigned_identity.this[ra.identity_key].principal_id : ra.principal_id
      principal_type                   = ra.principal_type
      condition                        = ra.condition
      condition_version                = ra.condition_version
      description                      = ra.description
      skip_service_principal_aad_check = ra.skip_service_principal_aad_check
    }
  }
}

resource "azurerm_user_assigned_identity" "this" {
  for_each = var.identities

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  tags                = var.common_tags

  lifecycle {
    precondition {
      condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_-]{2,127}$", each.value.name))
      error_message = "Identity name must be 3-128 chars, start alphanumeric, and contain only alphanumerics, hyphen or underscore."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_role_assignment" "this" {
  for_each = local.role_assignments

  scope                            = each.value.scope
  role_definition_id               = each.value.role_definition_id
  role_definition_name             = each.value.role_definition_name
  principal_id                     = each.value.principal_id
  principal_type                   = each.value.principal_type
  condition                        = each.value.condition
  condition_version                = each.value.condition_version
  description                      = each.value.description
  skip_service_principal_aad_check = each.value.skip_service_principal_aad_check

  lifecycle {
    precondition {
      condition     = (each.value.role_definition_name == null) != (each.value.role_definition_id == null)
      error_message = "Exactly one of role_definition_name or role_definition_id must be set."
    }

    precondition {
      condition     = each.value.role_definition_name == null || !contains(["Owner", "Contributor", "User Access Administrator"], each.value.role_definition_name)
      error_message = "Broad roles Owner/Contributor/User Access Administrator are not allowed; use a least-privilege role."
    }

    precondition {
      condition     = each.value.scope != null && startswith(trimspace(each.value.scope), "/") && each.value.principal_id != null && length(trimspace(each.value.principal_id)) > 0
      error_message = "Role assignment requires an Azure resource scope and principal_id."
    }

    precondition {
      condition     = each.value.condition_version == null || each.value.condition != null
      error_message = "condition must be provided when condition_version is set."
    }
  }
}
