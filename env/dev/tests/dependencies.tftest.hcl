# ============================================================
# DEPENDENCY TESTS — Cross-module key references must resolve (dev)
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

run "resource_groups_referenced_exist" {
  command = plan

  assert {
    condition = alltrue([
      for key, vnet in var.vnets : contains(keys(var.resource_groups), vnet.resource_group_key)
    ])
    error_message = "Every VNet must reference an existing resource group key."
  }
}

run "subnets_reference_existing_vnet_and_rg" {
  command = plan

  assert {
    condition = alltrue([
      for key, subnet in var.subnets :
      contains(keys(var.vnets), subnet.vnet_key) &&
      contains(keys(var.resource_groups), subnet.resource_group_key)
    ])
    error_message = "Every subnet must reference an existing VNet and resource group key."
  }
}

run "nsg_associations_reference_existing_subnet_and_nsg" {
  command = plan

  assert {
    condition = alltrue([
      for key, assoc in var.nsg_associations :
      contains(keys(var.subnets), assoc.subnet_key) &&
      contains(keys(var.network_security_groups), assoc.nsg_key)
    ])
    error_message = "NSG associations must reference existing subnets and NSGs."
  }
}

run "route_table_associations_reference_existing_objects" {
  command = plan

  assert {
    condition = alltrue([
      for key, assoc in var.route_table_associations :
      contains(keys(var.subnets), assoc.subnet_key) &&
      contains(keys(var.route_tables), assoc.route_table_key)
    ])
    error_message = "Route table associations must reference existing subnets and route tables."
  }
}

run "nics_reference_existing_subnets" {
  command = plan

  assert {
    condition = alltrue([
      for key, nic in var.network_interfaces :
      contains(keys(var.subnets), nic.subnet_key) &&
      contains(keys(var.resource_groups), nic.resource_group_key)
    ])
    error_message = "Every NIC must reference an existing subnet and resource group key."
  }
}

run "linux_vms_reference_existing_nics" {
  command = plan

  assert {
    condition = alltrue([
      for key, vm in var.virtual_machines :
      contains(keys(var.network_interfaces), vm.nic_key) &&
      contains(keys(var.resource_groups), vm.resource_group_key)
    ])
    error_message = "Every Linux VM must reference an existing NIC and resource group key."
  }
}

run "backup_protection_references_existing_vms" {
  command = plan

  assert {
    condition = alltrue([
      for key, prot in var.vm_backup_protection :
      contains(keys(var.virtual_machines), key)
    ])
    error_message = "VM backup protection must reference existing Linux VM keys."
  }
}

run "peering_endpoints_reference_existing_vnets" {
  command = plan

  assert {
    condition = alltrue([
      for key, p in var.vnet_peerings :
      contains(keys(var.vnets), p.source_vnet_key) &&
      contains(keys(var.vnets), p.remote_vnet_key) &&
      contains(keys(var.resource_groups), p.source_vnet_resource_group_key)
    ])
    error_message = "VNet peerings must reference existing VNet and resource group keys."
  }
}

run "private_endpoint_subnets_and_dns_reference_existing_objects" {
  command = plan

  assert {
    condition = alltrue([
      for key, pe in var.private_endpoints :
      contains(keys(var.subnets), pe.subnet_key) &&
      contains(keys(var.resource_groups), pe.resource_group_key) &&
      contains(keys(var.private_dns_zones), pe.private_dns_zone_group.dns_zone_key)
    ])
    error_message = "Private endpoints must reference existing subnets, resource groups, and DNS zones."
  }
}

run "dns_vnet_links_reference_existing_objects" {
  command = plan

  assert {
    condition = alltrue([
      for key, link in var.private_dns_zone_vnet_links :
      contains(keys(var.private_dns_zones), link.dns_zone_key) &&
      contains(keys(var.vnets), link.vnet_key)
    ])
    error_message = "Private DNS zone VNet links must reference existing DNS zones and VNets."
  }
}

run "database_children_reference_existing_servers" {
  command = plan

  assert {
    condition = (
      alltrue([
        for key, db in var.postgresql_databases :
        contains(keys(var.postgresql_flexible_servers), db.server_key)
      ]) &&
      alltrue([
        for key, db in var.mysql_databases :
        contains(keys(var.mysql_flexible_servers), db.server_key)
      ])
    )
    error_message = "Databases must reference existing flexible server keys."
  }
}

run "vmss_subnets_reference_existing_subnets" {
  command = plan

  assert {
    condition = alltrue([
      for key, vmss in var.vmss_scale_sets :
      contains(keys(var.subnets), vmss.subnet_key) &&
      contains(keys(var.resource_groups), vmss.resource_group_key)
    ])
    error_message = "VMSS must reference existing subnets and resource groups."
  }
}
