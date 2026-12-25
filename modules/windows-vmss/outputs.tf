# ============================================================
# WINDOWS VM SCALE SET MODULE — OUTPUTS
# ============================================================

output "windows_vmss_scale_sets" {
  description = "Map of Windows VMSS key -> { id, name, unique_id, principal_id }."
  value = {
    for key, vmss in azurerm_windows_virtual_machine_scale_set.this :
    key => {
      id           = vmss.id
      name         = vmss.name
      unique_id    = vmss.unique_id
      principal_id = try(vmss.identity[0].principal_id, null)
    }
  }
}
