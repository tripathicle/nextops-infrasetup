# Reusable workload identity module: user-assigned identities and federated
# credentials for AKS OIDC. No secrets or connection strings are stored here.

resource "azurerm_user_assigned_identity" "this" {
  for_each = var.managed_identities

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  tags                = merge(var.common_tags, each.value.tags)

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  scope                            = each.value.scope
  role_definition_name             = each.value.role_definition_name
  principal_id                     = each.value.principal_id
  skip_service_principal_aad_check = each.value.skip_service_principal_aad_check

  lifecycle {
    precondition {
      condition     = can(regex("^/subscriptions/|^/providers/", each.value.scope))
      error_message = "role assignment scope must be an Azure resource ID."
    }
    precondition {
      condition     = length(trimspace(each.value.principal_id)) > 0
      error_message = "role assignment principal_id must not be empty."
    }
  }
}

resource "azurerm_federated_identity_credential" "this" {
  for_each = var.federated_identity_credentials

  name                      = each.value.name
  user_assigned_identity_id = azurerm_user_assigned_identity.this[each.value.identity_key].id
  issuer                    = each.value.issuer_url
  subject                   = each.value.subject
  audience                  = each.value.audience

  lifecycle {
    precondition {
      condition     = contains(keys(var.managed_identities), each.value.identity_key)
      error_message = "identity_key '${each.value.identity_key}' does not exist."
    }
    precondition {
      condition     = can(regex("^https://", each.value.issuer_url))
      error_message = "issuer_url must be an HTTPS OIDC issuer URL."
    }
  }
}
