# ============================================================
# VM SCALE SET MODULE — AzureRM 5.16.0
# ============================================================
# Azure VMSS (Virtual Machine Scale Set) for stateless workloads.
# Supports autoscaling, zone redundancy, managed disks.
#
# AzureRM 5.x notes:
#   - sku_name: Standard_B1s / Standard_B2s / Standard_D2s_v3 etc.
#   - instances: 0 (autoscale) or fixed count
#   - upgrade_mode: Automatic | Manual | Rolling
#   - overprovision: true (faster scaling)
#   - zone_balance: true (balance across zones)
# ============================================================

resource "azurerm_linux_virtual_machine_scale_set" "this" {
  for_each = var.vmss_scale_sets

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location

  sku            = each.value.sku
  instances      = each.value.instances
  admin_username = each.value.admin_username

  disable_password_authentication = each.value.disable_password_auth

  admin_password = (
    each.value.disable_password_auth == false
    ? each.value.admin_password
    : null
  )

  admin_ssh_key {
    username = each.value.admin_username
    public_key = (
      each.value.ssh_public_key != null
      ? each.value.ssh_public_key
      : var.admin_ssh_public_key
    )
  }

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

  upgrade_mode  = each.value.upgrade_mode
  overprovision = each.value.overprovision

  # Zone redundancy — pass zones for HA
  zones = each.value.zones

  # Boot diagnostics (managed) — pre-existing behavior; opt-out via variable
  dynamic "boot_diagnostics" {
    for_each = each.value.boot_diagnostics_enabled ? [1] : []
    content {}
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

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = contains(["UserAssigned", "SystemAssigned, UserAssigned"], identity.value.type) ? identity.value.identity_ids : null
    }
  }

  proximity_placement_group_id = each.value.proximity_placement_group_id

  # Custom data — cloud-init
  custom_data = (
    length(trimspace(try(each.value.custom_data, ""))) > 0
    ? base64encode(each.value.custom_data)
    : null
  )

  # Autoscaling (optional — if null, manual scaling)
  dynamic "automatic_instance_repair" {
    for_each = each.value.automatic_instance_repair_enabled ? [1] : []
    content {
      enabled      = true
      grace_period = "PT10M"
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "VMSS name must not be empty."
    }

    precondition {
      condition     = can(regex("^[a-z0-9-]{3,64}$", each.value.name))
      error_message = "VMSS name must be 3-64 chars, lowercase alphanumeric and hyphens only."
    }

    precondition {
      condition     = contains(["Manual", "Automatic", "Rolling"], each.value.upgrade_mode)
      error_message = "upgrade_mode must be 'Manual', 'Automatic', or 'Rolling'."
    }

    precondition {
      condition     = each.value.instances >= 0 && each.value.instances <= 1000
      error_message = "instances must be between 0 and 1000."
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
      condition     = each.value.disable_password_auth == true || (each.value.admin_password != null && length(trimspace(each.value.admin_password)) > 0)
      error_message = "If password authentication is enabled, admin_password must be provided."
    }

    precondition {
      condition = alltrue([
        for z in each.value.zones :
        contains(["1", "2", "3"], z)
      ])
      error_message = "zones must contain only '1', '2', or '3'."
    }
  }
}