# ============================================================
# KEY VAULT KEY MODULE — OUTPUTS
# ============================================================

output "key_vault_keys" {
  description = "Map of key key -> { id, versionless_id, name, key_vault_id }."
  value = {
    for key, k in azurerm_key_vault_key.this :
    key => {
      id             = k.id
      versionless_id = k.versionless_id
      name           = k.name
      key_vault_id   = var.key_vault_keys[key].key_vault_id
    }
  }
}
