# ============================================================
# AZURE BACKUP MODULE — OUTPUTS
# ============================================================

output "backup" {
  description = "Backup configuration details."
  value = {
    recovery_services_vault_id   = azurerm_recovery_services_vault.this.id
    recovery_services_vault_name = azurerm_recovery_services_vault.this.name
    backup_policy_id             = azurerm_backup_policy_vm.this.id
    backup_policy_name           = azurerm_backup_policy_vm.this.name
    protected_vms                = { for k, v in azurerm_backup_protected_vm.this : k => v.id }
  }
}
output "data_protection_vaults" {
  description = "Map of data protection vault key -> { id, name }."
  value = {
    for key, vault in azurerm_data_protection_backup_vault.this :
    key => { id = vault.id, name = vault.name }
  }
}

output "kubernetes_backups" {
  description = "Map of AKS backup key -> { policy_id, instance_id }."
  value = {
    for key, instance in azurerm_data_protection_backup_instance_kubernetes_cluster.this :
    key => {
      policy_id   = azurerm_data_protection_backup_policy_kubernetes_cluster.this[key].id
      instance_id = instance.id
    }
  }
}
