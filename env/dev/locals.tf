# ============================================================
# PARENT LOCALS — dev
# ============================================================
# Derived values and cross-module wiring.
# Only locals required by the resource_group module are
# defined here. Additional locals are added as each child
# module is wired into main.tf.
# ============================================================

locals {
  # Workload naming
  workload_name = var.project_name

  # Resource group keys (logical identifiers matching var.resource_groups)
  rg_keys = {
    hub   = "hub"
    spoke = "spoke"
  }

  # Common governance tags — merged with project/environment/managed_by
  # so every resource gets a consistent tag set regardless of caller input.
  common_tags = merge(var.common_tags, {
    project     = var.project_name
    environment = var.environment
    managed_by  = "terraform"
  })

  sa_key = "spoke"

  hub_vnets = {
    for key, vnet in var.vnets :
    key => vnet if key == "hub"
  }

  spoke_vnets = {
    for key, vnet in var.vnets :
    key => vnet if key == "spoke"
  }

  # ... existing locals ...

  # Split var.subnets into hub and spoke groups so each module
  # receives only subnets belonging to its VNet.
  hub_subnets = {
    for key, subnet in var.subnets :
    key => subnet if subnet.vnet_key == "hub"
  }

  spoke_subnets = {
    for key, subnet in var.subnets :
    key => subnet if subnet.vnet_key == "spoke"
  }

  # ... existing locals ...

  # Remote VNet IDs keyed by peering key.
  # Must match the keys in var.vnet_peerings.
  vnet_remote_ids = {
    hub_to_spoke = module.spoke_vnet.vnets["spoke"].id
    spoke_to_hub = module.hub_vnet.vnets["hub"].id
  }


  # ... existing locals ...

  kv_key = "kv_workload"


  private_endpoints = {
    key_vault = {
      name               = "pe-keyvault-${var.project_name}-${var.environment}"
      resource_group_key = "hub"
      subnet_key         = "spoke_pe"

      private_service_connection = {
        name                           = "psc-keyvault-${var.project_name}-${var.environment}"
        private_connection_resource_id = module.key_vault.key_vaults[local.kv_key].id
        subresource_names              = ["vault"]
        is_manual_connection           = false
      }
      private_dns_zone_group = {
        name         = "keyvault-dns-zone-group"
        dns_zone_key = "keyvault"
      }
    }

    storage = {
      name               = "pe-storage-${var.project_name}-${var.environment}"
      resource_group_key = "spoke"
      subnet_key         = "spoke_pe"

      private_service_connection = {
        name                           = "psc-storage-${var.project_name}-${var.environment}"
        private_connection_resource_id = module.storage_account.storage_accounts[local.sa_key].id
        subresource_names              = ["blob"]
        is_manual_connection           = false
      }
      private_dns_zone_group = {
        name         = "storage-dns-zone-group"
        dns_zone_key = "storage_blob"
      }
    }
  }

}




locals {
  key_vault_keys_resolved = {
    for key, k in var.key_vault_keys : key => {
      name            = k.name
      key_vault_id    = module.key_vault.key_vaults[k.key_vault_key].id
      key_type        = k.key_type
      key_size        = k.key_size
      key_opts        = k.key_opts
      expiration_date = k.expiration_date
      not_before_date = k.not_before_date
    }
  }

  disk_encryption_sets_resolved = {
    for key, des in var.disk_encryption_sets : key => {
      name                      = des.name
      resource_group_key        = des.resource_group_key
      key_vault_key_id          = des.auto_key_rotation_enabled ? module.key_vault_key.key_vault_keys[des.key_vault_key].versionless_id : module.key_vault_key.key_vault_keys[des.key_vault_key].id
      key_vault_id              = module.key_vault_key.key_vault_keys[des.key_vault_key].key_vault_id
      identity_type             = des.identity_type
      identity_ids              = des.identity_ids
      auto_key_rotation_enabled = des.auto_key_rotation_enabled
      encryption_type           = des.encryption_type
    }
  }

  windows_vms_resolved = {
    for key, vm in var.windows_virtual_machines : key => {
      name                         = vm.name
      resource_group_key           = vm.resource_group_key
      nic_key                      = vm.nic_key
      zones                        = vm.zones
      size                         = vm.size
      admin_username               = vm.admin_username
      admin_password               = vm.admin_password
      source_image_reference       = vm.source_image_reference
      os_disk                      = vm.os_disk
      data_disks                   = vm.data_disks
      custom_data                  = vm.custom_data
      automatic_updates_enabled    = vm.automatic_updates_enabled
      patch_mode                   = vm.patch_mode
      provision_vm_agent           = vm.provision_vm_agent
      allow_extension_operations   = vm.allow_extension_operations
      secure_boot_enabled          = vm.secure_boot_enabled
      vtpm_enabled                 = vm.vtpm_enabled
      boot_diagnostics_enabled     = vm.boot_diagnostics_enabled
      license_type                 = vm.license_type
      timezone                     = vm.timezone
      computer_name                = vm.computer_name
      availability_set_id          = vm.availability_set_key != null ? module.availability.availability_sets[vm.availability_set_key].id : null
      proximity_placement_group_id = vm.proximity_placement_group_key != null ? module.availability.proximity_placement_groups[vm.proximity_placement_group_key].id : null
      dedicated_host_id            = vm.dedicated_host_id
      identity = vm.identity == null ? null : {
        type         = vm.identity.type
        identity_ids = vm.identity.identity_key != null ? concat(vm.identity.identity_ids, [module.managed_identity.identities[vm.identity.identity_key].id]) : vm.identity.identity_ids
      }
    }
  }

  windows_vmss_resolved = {
    for key, vmss in var.windows_vmss_scale_sets : key => {
      name                              = vmss.name
      resource_group_key                = vmss.resource_group_key
      subnet_key                        = vmss.subnet_key
      sku                               = vmss.sku
      instances                         = vmss.instances
      upgrade_mode                      = vmss.upgrade_mode
      overprovision                     = vmss.overprovision
      zones                             = vmss.zones
      zone_balance                      = vmss.zone_balance
      automatic_instance_repair_enabled = vmss.automatic_instance_repair_enabled
      load_balancer_backend_pool_ids    = vmss.load_balancer_backend_pool_ids
      admin_username                    = vmss.admin_username
      admin_password                    = vmss.admin_password
      computer_name_prefix              = vmss.computer_name_prefix
      custom_data                       = vmss.custom_data
      secure_boot_enabled               = vmss.secure_boot_enabled
      vtpm_enabled                      = vmss.vtpm_enabled
      boot_diagnostics_enabled          = vmss.boot_diagnostics_enabled
      license_type                      = vmss.license_type
      timezone                          = vmss.timezone
      proximity_placement_group_id      = vmss.proximity_placement_group_key != null ? module.availability.proximity_placement_groups[vmss.proximity_placement_group_key].id : null
      identity = vmss.identity == null ? null : {
        type         = vmss.identity.type
        identity_ids = vmss.identity.identity_key != null ? concat(vmss.identity.identity_ids, [module.managed_identity.identities[vmss.identity.identity_key].id]) : vmss.identity.identity_ids
      }
      source_image_reference = vmss.source_image_reference
      os_disk                = vmss.os_disk
      data_disks             = vmss.data_disks
    }
  }

  vm_ids = merge(
    { for key, vm in module.linux_vm.virtual_machines : key => vm.id },
    { for key, vm in module.windows_vm.windows_virtual_machines : key => vm.id }
  )

  vmss_ids = merge(
    { for key, vmss in module.vmss.vmss_scale_sets : key => vmss.id },
    { for key, vmss in module.windows_vmss.windows_vmss_scale_sets : key => vmss.id }
  )

  vm_extensions_resolved = {
    for key, ext in var.vm_extensions : key => {
      name                        = ext.name
      virtual_machine_id          = local.vm_ids[ext.vm_key]
      publisher                   = ext.publisher
      type                        = ext.type
      type_handler_version        = ext.type_handler_version
      auto_upgrade_minor_version  = ext.auto_upgrade_minor_version
      automatic_upgrade_enabled   = ext.automatic_upgrade_enabled
      settings                    = ext.settings
      protected_settings          = ext.protected_settings
      provision_after_extensions  = ext.provision_after_extensions
      failure_suppression_enabled = ext.failure_suppression_enabled
    }
  }

  vmss_extensions_resolved = {
    for key, ext in var.vmss_extensions : key => {
      name                         = ext.name
      virtual_machine_scale_set_id = local.vmss_ids[ext.vmss_key]
      publisher                    = ext.publisher
      type                         = ext.type
      type_handler_version         = ext.type_handler_version
      auto_upgrade_minor_version   = ext.auto_upgrade_minor_version
      automatic_upgrade_enabled    = ext.automatic_upgrade_enabled
      settings                     = ext.settings
      protected_settings           = ext.protected_settings
      provision_after_extensions   = ext.provision_after_extensions
      failure_suppression_enabled  = ext.failure_suppression_enabled
    }
  }

  dcr_associations_resolved = {
    for key, assoc in var.data_collection_rule_associations : key => {
      name                        = assoc.name
      target_resource_id          = assoc.target_resource_id != null ? assoc.target_resource_id : assoc.target_vm_key != null ? local.vm_ids[assoc.target_vm_key] : local.vmss_ids[assoc.target_vmss_key]
      data_collection_rule_key    = assoc.data_collection_rule_key
      data_collection_endpoint_id = assoc.data_collection_endpoint_id
      description                 = assoc.description
    }
  }
}
