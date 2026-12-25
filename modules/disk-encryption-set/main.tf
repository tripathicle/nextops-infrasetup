# ============================================================
# DISK ENCRYPTION SET MODULE — AzureRM 5.16.0
# ============================================================
# Customer-managed key encryption sets. Grants each set's identity
# the least-privilege "Key Vault Crypto Service Encryption User"
# role on the target Key Vault.
# ============================================================

resource "azurerm_disk_encryption_set" "this" {
  for_each = var.disk_encryption_sets

  name                      = each.value.name
  resource_group_name       = var.resource_groups[each.value.resource_group_key].name
  location                  = var.resource_groups[each.value.resource_group_key].location
  key_vault_key_id          = each.value.key_vault_key_id
  auto_key_rotation_enabled = each.value.auto_key_rotation_enabled
  encryption_type           = each.value.encryption_type
  tags                      = var.common_tags

  identity {
    type         = each.value.identity_type
    identity_ids = contains(["UserAssigned", "SystemAssigned, UserAssigned"], each.value.identity_type) ? each.value.identity_ids : null
  }

  lifecycle {
    precondition {
      condition     = can(regex("^[a-zA-Z0-9-]{1,80}$", each.value.name))
      error_message = "Disk Encryption Set name must be 1-80 chars, alphanumeric and hyphens only."
    }

    precondition {
      condition     = contains(["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], each.value.identity_type)
      error_message = "identity_type must be SystemAssigned, UserAssigned or 'SystemAssigned, UserAssigned'."
    }

    precondition {
      condition     = !contains(["UserAssigned", "SystemAssigned, UserAssigned"], each.value.identity_type) || length(each.value.identity_ids) > 0
      error_message = "identity_ids is required for UserAssigned identity types."
    }

    precondition {
      condition     = contains(["EncryptionAtRestWithCustomerKey", "EncryptionAtRestWithPlatformAndCustomerKeys", "ConfidentialVmEncryptedWithCustomerKey"], each.value.encryption_type)
      error_message = "Invalid encryption_type."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = length(trimspace(each.value.key_vault_key_id)) > 0 && length(trimspace(each.value.key_vault_id)) > 0
      error_message = "key_vault_key_id and key_vault_id must be provided."
    }
  }
}

resource "azurerm_role_assignment" "des_key_vault" {
  for_each = var.disk_encryption_sets

  scope                            = each.value.key_vault_id
  role_definition_name             = "Key Vault Crypto Service Encryption User"
  principal_id                     = azurerm_disk_encryption_set.this[each.key].identity[0].principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
  description                      = "Allow Disk Encryption Set ${each.value.name} to wrap/unwrap keys in the Key Vault."
}
