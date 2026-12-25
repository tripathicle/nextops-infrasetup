# ============================================================
# VM EXTENSIONS MODULE — OUTPUTS
# ============================================================

output "vm_extensions" {
  description = "Map of extension key -> { id, name }."
  value = {
    for key, extension in azurerm_virtual_machine_extension.vm :
    key => {
      id   = extension.id
      name = extension.name
    }
  }
}

output "vmss_extensions" {
  description = "Map of extension key -> { id, name }."
  value = {
    for key, extension in azurerm_virtual_machine_scale_set_extension.vmss :
    key => {
      id   = extension.id
      name = extension.name
    }
  }
}
