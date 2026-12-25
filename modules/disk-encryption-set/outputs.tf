# ============================================================
# DISK ENCRYPTION SET MODULE — OUTPUTS
# ============================================================

output "disk_encryption_sets" {
  description = "Map of DES key -> { id, name, key_vault_key_url, principal_id, identity_type }."
  value = {
    for key, des in azurerm_disk_encryption_set.this :
    key => {
      id                = des.id
      name              = des.name
      key_vault_key_url = des.key_vault_key_url
      principal_id      = des.identity[0].principal_id
      identity_type     = des.identity[0].type
    }
  }
}
