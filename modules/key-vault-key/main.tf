# ============================================================
# KEY VAULT KEY MODULE — AzureRM 5.16.0
# ============================================================
# Customer-managed keys for disk encryption sets. Keys are stored
# in the existing RBAC-enabled, purge-protected Key Vault.
# ============================================================

resource "azurerm_key_vault_key" "this" {
  for_each = var.key_vault_keys

  name            = each.value.name
  key_vault_id    = each.value.key_vault_id
  key_type        = each.value.key_type
  key_size        = each.value.key_size
  key_opts        = each.value.key_opts
  expiration_date = each.value.expiration_date
  not_before_date = each.value.not_before_date
  tags            = var.common_tags

  lifecycle {
    precondition {
      condition     = can(regex("^[a-zA-Z0-9-]{1,127}$", each.value.name))
      error_message = "Key Vault key name must be 1-127 chars, alphanumeric and hyphens only."
    }

    precondition {
      condition     = contains(["RSA", "RSA-HSM", "EC", "EC-HSM"], each.value.key_type)
      error_message = "key_type must be RSA, RSA-HSM, EC or EC-HSM."
    }

    precondition {
      condition     = each.value.key_size > 0
      error_message = "key_size must be greater than zero."
    }

    precondition {
      condition = length(each.value.key_opts) > 0 && alltrue([
        for opt in each.value.key_opts :
        contains(["decrypt", "encrypt", "sign", "unwrapKey", "verify", "wrapKey", "import"], opt)
      ])
      error_message = "key_opts must be a non-empty list of valid Key Vault key operations."
    }

    precondition {
      condition     = length(trimspace(each.value.key_vault_id)) > 0
      error_message = "key_vault_id must be provided."
    }
  }
}
