# ============================================================
# WINDOWS VM SCALE SET MODULE — AzureRM 5.16.0
# ============================================================
# Windows Virtual Machine Scale Set with optional managed
# identity, Trusted Launch, CMK OS/data disks and boot diagnostics.
# ============================================================

resource "azurerm_windows_virtual_machine_scale_set" "this" {
  for_each = var.windows_vmss_scale_sets

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location

  sku       = each.value.sku
  instances = each.value.instances

  admin_username = each.value.admin_username
  admin_password = each.value.admin_password

  computer_name_prefix = each.value.computer_name_prefix
  custom_data          = length(trimspace(each.value.custom_data)) > 0 ? base64encode(each.value.custom_data) : null

  upgrade_mode        = each.value.upgrade_mode
  overprovision       = each.value.overprovision
  zones               = each.value.zones
  zone_balance        = each.value.zone_balance
  secure_boot_enabled = each.value.secure_boot_enabled
  vtpm_enabled        = each.value.vtpm_enabled
  license_type        = each.value.license_type
  timezone            = each.value.timezone

  proximity_placement_group_id = each.value.proximity_placement_group_id

  source_image_reference {
    publisher = each.value.source_image_reference.publisher
    offer     = each.value.source_image_reference.offer
    sku       = each.value.source_image_reference.sku
    version   = each.value.source_image_reference.version
  }

  os_disk {
    storage_account_type   = each.value.os_disk.storage_account_type
    caching                = each.value.os_disk.caching
    disk_size_gb           = each.value.os_disk.disk_size_gb
    disk_encryption_set_id = each.value.os_disk.disk_encryption_set_id
  }

  dynamic "data_disk" {
    for_each = each.value.data_disks
    content {
      name                   = data_disk.value.name
      caching                = data_disk.value.caching
      create_option          = data_disk.value.create_option
      disk_size_gb           = data_disk.value.disk_size_gb
      lun                    = data_disk.value.lun
      storage_account_type   = data_disk.value.storage_account_type
      disk_encryption_set_id = data_disk.value.disk_encryption_set_id
    }
  }

  network_interface {
    name    = "${each.value.name}-nic"
    primary = true

    ip_configuration {
      name                                   = "ipconfig"
      primary                                = true
      subnet_id                              = var.subnets[each.value.subnet_key].id
      load_balancer_backend_address_pool_ids = each.value.load_balancer_backend_pool_ids
    }
  }

  dynamic "boot_diagnostics" {
    for_each = each.value.boot_diagnostics_enabled ? [1] : []
    content {}
  }

  dynamic "automatic_instance_repair" {
    for_each = each.value.automatic_instance_repair_enabled ? [1] : []
    content {
      enabled      = true
      grace_period = "PT10M"
    }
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
      condition     = can(regex("^[a-z0-9-]{3,64}$", each.value.name))
      error_message = "VMSS name must be 3-64 chars, lowercase alphanumeric and hyphens only."
    }

    precondition {
      condition     = length(trimspace(each.value.admin_password)) > 0
      error_message = "Windows VMSS admin_password must not be empty."
    }

    precondition {
      condition     = each.value.instances >= 0 && each.value.instances <= 1000
      error_message = "instances must be between 0 and 1000."
    }

    precondition {
      condition     = contains(["Manual", "Automatic", "Rolling"], each.value.upgrade_mode)
      error_message = "upgrade_mode must be Manual, Automatic or Rolling."
    }

    precondition {
      condition     = contains(keys(var.subnets), each.value.subnet_key)
      error_message = "subnet_key '${each.value.subnet_key}' does not exist."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = alltrue([for z in each.value.zones : contains(["1", "2", "3"], z)])
      error_message = "zones must contain only '1', '2' or '3'."
    }

    precondition {
      condition     = each.value.identity == null || !contains(["UserAssigned", "SystemAssigned, UserAssigned"], each.value.identity.type) || length(each.value.identity.identity_ids) > 0
      error_message = "identity_ids is required for UserAssigned identity types."
    }

    precondition {
      condition     = each.value.identity == null || contains(["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], each.value.identity.type)
      error_message = "VMSS identity type must be SystemAssigned, UserAssigned or 'SystemAssigned, UserAssigned'."
    }
  }
}
