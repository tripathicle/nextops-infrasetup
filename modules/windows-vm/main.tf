# ============================================================
# WINDOWS VIRTUAL MACHINE MODULE — AzureRM 5.16.0
# ============================================================
# Consumes existing NICs. Managed Identity, boot diagnostics,
# customer-managed disk encryption and Trusted Launch are opt-in.
# ============================================================

resource "azurerm_windows_virtual_machine" "vm" {
  for_each = var.windows_virtual_machines

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  size                = each.value.size
  zone                = try(each.value.zones[0], null)

  admin_username = each.value.admin_username
  admin_password = each.value.admin_password

  network_interface_ids = [var.network_interfaces[each.value.nic_key].id]

  custom_data = length(trimspace(each.value.custom_data)) > 0 ? base64encode(each.value.custom_data) : null

  automatic_updates_enabled  = each.value.automatic_updates_enabled
  patch_mode                 = each.value.patch_mode
  provision_vm_agent         = each.value.provision_vm_agent
  allow_extension_operations = each.value.allow_extension_operations
  secure_boot_enabled        = each.value.secure_boot_enabled
  vtpm_enabled               = each.value.vtpm_enabled
  license_type               = each.value.license_type
  timezone                   = each.value.timezone
  computer_name              = each.value.computer_name

  availability_set_id          = each.value.availability_set_id
  proximity_placement_group_id = each.value.proximity_placement_group_id
  dedicated_host_id            = each.value.dedicated_host_id

  os_disk {
    name                   = "${each.value.name}-osdisk"
    caching                = each.value.os_disk.caching
    storage_account_type   = each.value.os_disk.storage_account_type
    disk_size_gb           = each.value.os_disk.disk_size_gb
    disk_encryption_set_id = each.value.os_disk.disk_encryption_set_id
  }

  source_image_reference {
    publisher = each.value.source_image_reference.publisher
    offer     = each.value.source_image_reference.offer
    sku       = each.value.source_image_reference.sku
    version   = each.value.source_image_reference.version
  }

  dynamic "boot_diagnostics" {
    for_each = each.value.boot_diagnostics_enabled ? [1] : []
    content {}
  }

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = contains(["UserAssigned", "SystemAssigned, UserAssigned"], identity.value.type) ? identity.value.identity_ids : null
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.admin_password)) > 0
      error_message = "Windows VM admin_password must not be empty."
    }

    precondition {
      condition     = contains(keys(var.network_interfaces), each.value.nic_key)
      error_message = "nic_key '${each.value.nic_key}' does not exist in var.network_interfaces."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = each.value.identity == null || !contains(["UserAssigned", "SystemAssigned, UserAssigned"], each.value.identity.type) || length(each.value.identity.identity_ids) > 0
      error_message = "identity_ids is required for UserAssigned identity types."
    }

    precondition {
      condition     = each.value.identity == null || contains(["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], each.value.identity.type)
      error_message = "VM identity type must be SystemAssigned, UserAssigned or 'SystemAssigned, UserAssigned'."
    }
  }
}

locals {
  data_disks = flatten([
    for vm_key, vm in var.windows_virtual_machines : [
      for disk in vm.data_disks : merge(disk, {
        vm_key             = vm_key
        resource_group_key = vm.resource_group_key
      })
    ]
  ])

  data_disks_map = {
    for disk in local.data_disks : "${disk.vm_key}::${disk.name}" => disk
  }
}

resource "azurerm_managed_disk" "data" {
  for_each = local.data_disks_map

  name                   = "${each.value.vm_key}-${each.value.name}"
  location               = var.resource_groups[each.value.resource_group_key].location
  resource_group_name    = var.resource_groups[each.value.resource_group_key].name
  storage_account_type   = each.value.storage_account_type
  create_option          = each.value.create_option
  disk_size_gb           = each.value.disk_size_gb
  disk_encryption_set_id = each.value.disk_encryption_set_id
  tags                   = var.common_tags

  lifecycle {
    precondition {
      condition     = each.value.disk_size_gb >= 1 && each.value.disk_size_gb <= 32767
      error_message = "Data disk size must be between 1 and 32767 GB."
    }

    precondition {
      condition     = each.value.lun >= 0 && each.value.lun <= 63
      error_message = "Data disk LUN must be between 0 and 63."
    }
  }
}

resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  for_each = local.data_disks_map

  managed_disk_id    = azurerm_managed_disk.data[each.key].id
  virtual_machine_id = azurerm_windows_virtual_machine.vm[each.value.vm_key].id
  lun                = each.value.lun
  caching            = each.value.caching
}
