# ============================================================
# COMPUTE TESTS — Linux VMs, data disks, VMSS, PaaS DB (dev)
# ============================================================

mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "00000000-0000-0000-0000-000000000000"
      client_id       = "00000000-0000-0000-0000-000000000000"
      subscription_id = "00000000-0000-0000-0000-000000000000"
      object_id       = "00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  project_name = "nextops"
  environment  = "dev"
  location     = "swedencentral"
}

# ----------------------------------------------------------
# Positive: default compute configuration
# ----------------------------------------------------------

run "default_linux_vms_use_existing_nics_and_keyauth" {
  command = plan

  assert {
    condition = alltrue([
      for key, vm in var.virtual_machines :
      contains(keys(var.network_interfaces), vm.nic_key) &&
      vm.os_type == "Linux" &&
      vm.disable_password_auth == true
    ])
    error_message = "Linux VMs must reference existing NICs, use Linux OS type, and prefer SSH key auth."
  }
}

run "default_vm_data_disks_within_azure_limits" {
  command = plan

  assert {
    condition = alltrue([
      for key, vm in var.virtual_machines : alltrue([
        for disk in vm.data_disks :
        disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767 &&
        disk.lun >= 0 && disk.lun <= 63
      ])
    ])
    error_message = "VM data disks must be 1-32767 GB with LUN 0-63."
  }
}

run "default_vmss_capacity_and_zones_valid" {
  command = plan

  assert {
    condition = alltrue([
      for key, vmss in var.vmss_scale_sets :
      vmss.instances >= 0 && vmss.instances <= 1000 &&
      contains(["Manual", "Automatic", "Rolling"], vmss.upgrade_mode) &&
      length(vmss.zones) > 0 &&
      alltrue([for z in vmss.zones : contains(["1", "2", "3"], z)]) &&
      vmss.disable_password_auth == true
    ])
    error_message = "VMSS must have valid capacity, upgrade mode, zones, and use SSH key auth."
  }
}

run "default_vmss_image_and_os_disk_defined" {
  command = plan

  assert {
    condition = alltrue([
      for key, vmss in var.vmss_scale_sets :
      length(trimspace(vmss.sku)) > 0 &&
      length(trimspace(vmss.source_image_reference.publisher)) > 0 &&
      length(trimspace(vmss.source_image_reference.offer)) > 0 &&
      length(trimspace(vmss.source_image_reference.sku)) > 0 &&
      length(trimspace(vmss.source_image_reference.version)) > 0 &&
      vmss.os_disk.disk_size_gb >= 1 &&
      vmss.os_disk.disk_size_gb <= 4095
    ])
    error_message = "VMSS must define a valid image reference and OS disk size."
  }
}

run "default_database_vms_have_data_disks" {
  command = plan

  assert {
    condition = (
      alltrue([
        for key, vm in var.postgresql_vms :
        length(vm.data_disks) > 0 &&
        alltrue([
          for disk in vm.data_disks :
          disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767 && disk.lun >= 0 && disk.lun <= 63
        ])
      ]) &&
      alltrue([
        for key, vm in var.rabbitmq_vms :
        length(vm.data_disks) > 0 &&
        alltrue([
          for disk in vm.data_disks :
          disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767 && disk.lun >= 0 && disk.lun <= 63
        ])
      ]) &&
      alltrue([
        for key, vm in var.mysql_vms :
        length(vm.data_disks) > 0 &&
        alltrue([
          for disk in vm.data_disks :
          disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767 && disk.lun >= 0 && disk.lun <= 63
        ])
      ])
    )
    error_message = "Database VMs must define valid data disks."
  }
}

# ----------------------------------------------------------
# Negative: invalid compute configuration rejected
# ----------------------------------------------------------

run "empty_postgresql_flexible_servers_rejected" {
  command = plan

  variables {
    postgresql_flexible_servers = {}
  }

  expect_failures = [var.postgresql_flexible_servers]
}

run "empty_mysql_flexible_servers_rejected" {
  command = plan

  variables {
    mysql_flexible_servers = {}
  }

  expect_failures = [var.mysql_flexible_servers]
}

run "mysql_invalid_public_network_access_rejected" {
  command = plan

  variables {
    mysql_flexible_servers = {
      primary = {
        name                  = "nextops-dev-mysql-paas"
        resource_group_key    = "spoke"
        version               = "8.0.21"
        administrator_login   = "mysqladmin"
        sku_name              = "B_Standard_B1ms"
        storage_size_gb       = 20
        public_network_access = "Maybe"
      }
    }
  }

  expect_failures = [var.mysql_flexible_servers]
}
