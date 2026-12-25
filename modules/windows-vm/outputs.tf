# ============================================================
# WINDOWS VIRTUAL MACHINE MODULE — OUTPUTS
# ============================================================

output "windows_virtual_machines" {
  description = "Map of Windows VM key -> { id, name, private_ip_address, zone, nic_id, principal_id }."
  value = {
    for key, vm in azurerm_windows_virtual_machine.vm :
    key => {
      id                 = vm.id
      name               = vm.name
      private_ip_address = var.network_interfaces[var.windows_virtual_machines[key].nic_key].private_ip_address
      zone               = vm.zone
      nic_id             = var.network_interfaces[var.windows_virtual_machines[key].nic_key].id
      principal_id       = try(vm.identity[0].principal_id, null)
    }
  }
}
