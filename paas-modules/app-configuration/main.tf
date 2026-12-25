# Reusable Azure App Configuration module. Key Vault references are preferred
# over storing sensitive values in Terraform state.

resource "azurerm_app_configuration" "this" {
  for_each = var.app_configuration_stores

  name                       = each.value.name
  resource_group_name        = var.resource_groups[each.value.resource_group_key].name
  location                   = var.resource_groups[each.value.resource_group_key].location
  sku                        = each.value.sku
  local_auth_enabled         = each.value.local_auth_enabled
  public_network_access      = each.value.public_network_access
  purge_protection_enabled   = each.value.purge_protection_enabled
  soft_delete_retention_days = each.value.soft_delete_retention_days

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.type == "UserAssigned" ? identity.value.identity_ids : null
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(["free", "standard", "premium"], each.value.sku)
      error_message = "App Configuration sku must be free, standard or premium."
    }
    precondition {
      condition     = each.value.local_auth_enabled == false
      error_message = "local_auth_enabled must be false; use Entra ID/RBAC."
    }
    precondition {
      condition     = contains(["Enabled", "Disabled"], each.value.public_network_access)
      error_message = "public_network_access must be Enabled or Disabled."
    }
    precondition {
      condition     = each.value.soft_delete_retention_days >= 1 && each.value.soft_delete_retention_days <= 7
      error_message = "soft_delete_retention_days must be between 1 and 7."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_app_configuration_key" "this" {
  for_each = var.app_configuration_keys

  configuration_store_id = azurerm_app_configuration.this[each.value.configuration_store_key].id
  key                    = each.value.key
  value                  = each.value.value
  vault_key_reference    = each.value.vault_key_reference
  content_type           = each.value.content_type
  label                  = each.value.label
  locked                 = each.value.locked

  lifecycle {
    precondition {
      condition     = contains(keys(var.app_configuration_stores), each.value.configuration_store_key)
      error_message = "configuration_store_key '${each.value.configuration_store_key}' does not exist."
    }
    precondition {
      condition     = (each.value.value != null) != (each.value.vault_key_reference != null)
      error_message = "Configure exactly one of value or vault_key_reference for each key."
    }
  }
}
