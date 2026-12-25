# ============================================================
# PARENT MAIN — Hub-and-Spoke Landing Zone (dev)
# ============================================================
# Module orchestration only. No resources defined directly.
# ============================================================

# ----------------------------------------------------------
# 1. RESOURCE GROUPS (Hub, Spoke)
# ----------------------------------------------------------

module "resource_group" {
  source = "../../modules/resource-group"

  resource_groups = var.resource_groups
  common_tags     = local.common_tags
  prevent_destroy = var.prevent_destroy
}

# ----------------------------------------------------------
# 2. STORAGE ACCOUNT
# ----------------------------------------------------------

module "storage_account" {
  source = "../../modules/storage-account"

  storage_accounts   = var.storage_accounts
  storage_containers = var.storage_containers

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
  prevent_destroy = var.prevent_destroy
}

# ----------------------------------------------------------
# 3. HUB VNET — Platform Networking (RG: hub)
# ----------------------------------------------------------

module "hub_vnet" {
  source = "../../modules/vnet"

  vnets = local.hub_vnets

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 4. SPOKE VNET — Application Workload (RG: spoke)
# ----------------------------------------------------------

module "spoke_vnet" {
  source = "../../modules/vnet"

  vnets = local.spoke_vnets

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 5. HUB SUBNETS
# ----------------------------------------------------------

module "hub_subnets" {
  source = "../../modules/subnet"

  subnets = local.hub_subnets

  vnets           = module.hub_vnet.vnets
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 6. SPOKE SUBNETS
# ----------------------------------------------------------

module "spoke_subnets" {
  source = "../../modules/subnet"

  subnets = local.spoke_subnets

  vnets           = module.spoke_vnet.vnets
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 7. PUBLIC IPs (Hub AGW, Hub Bastion, Hub Firewall)
# ----------------------------------------------------------

module "public_ip" {
  source = "../../modules/public-ip"

  public_ips      = var.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 8. NSGs (Hub + Spoke)
# ----------------------------------------------------------

module "nsg" {
  source = "../../modules/nsg"

  network_security_groups = var.network_security_groups
  resource_groups         = module.resource_group.resource_groups
  common_tags             = local.common_tags
}

# ----------------------------------------------------------
# 9. NSG ASSOCIATIONS
# ----------------------------------------------------------

module "nsg_association" {
  source = "../../modules/nsg-association"

  nsg_associations = var.nsg_associations

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  network_security_groups = module.nsg.network_security_groups
}

# ----------------------------------------------------------
# 10. ROUTE TABLES (UDR — Forced Tunneling via Azure Firewall)
# ----------------------------------------------------------

module "route_table" {
  source = "../../modules/route-table"

  route_tables    = var.route_tables
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 11. ROUTE TABLE ASSOCIATIONS
# ----------------------------------------------------------

module "route_table_association" {
  source = "../../modules/route-table-association"

  route_table_associations = var.route_table_associations

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  route_tables = module.route_table.route_tables
}

# ----------------------------------------------------------
# 12. NETWORK INTERFACES (Spoke VMs)
# ----------------------------------------------------------

module "network_interface" {
  source = "../../modules/network-interface"

  network_interfaces = var.network_interfaces

  resource_groups = module.resource_group.resource_groups
  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  public_ips  = module.public_ip.public_ips
  common_tags = local.common_tags
}

# ----------------------------------------------------------
# 13. LINUX VMs (Frontend, Backend — Spoke)
# ----------------------------------------------------------

module "linux_vm" {
  source = "../../modules/linux-vm"

  virtual_machines = {
    for key, vm in var.virtual_machines :
    key => {
      name                   = vm.name
      resource_group_key     = vm.resource_group_key
      nic_key                = vm.nic_key
      zones                  = vm.zones
      os_type                = vm.os_type
      size                   = vm.size
      admin_username         = vm.admin_username
      admin_ssh_key          = vm.admin_ssh_key
      admin_password         = vm.admin_password
      source_image_reference = vm.source_image_reference
      os_disk = {
        caching                = vm.os_disk.caching
        storage_account_type   = vm.os_disk.storage_account_type
        disk_size_gb           = vm.os_disk.disk_size_gb
        disk_encryption_set_id = vm.os_disk.disk_encryption_set_id
      }
      data_disks = [
        for disk in vm.data_disks : {
          name                   = disk.name
          disk_size_gb           = disk.disk_size_gb
          lun                    = disk.lun
          caching                = disk.caching
          create_option          = disk.create_option
          storage_account_type   = disk.storage_account_type
          disk_encryption_set_id = disk.disk_encryption_set_id
        }
      ]
      custom_data = (
        key == "frontend"
        ? base64encode(templatefile("${path.module}/../../modules/linux-vm/cloud-init-frontend.tmpl", {}))
        : key == "backend"
        ? base64encode(templatefile("${path.module}/../../modules/linux-vm/cloud-init-backend.tmpl", {}))
        : try(vm.custom_data, "")
      )
      disable_password_auth        = vm.disable_password_auth
      boot_diagnostics_enabled     = vm.boot_diagnostics_enabled
      availability_set_id          = vm.availability_set_key != null ? module.availability.availability_sets[vm.availability_set_key].id : null
      proximity_placement_group_id = vm.proximity_placement_group_key != null ? module.availability.proximity_placement_groups[vm.proximity_placement_group_key].id : null
      dedicated_host_id            = vm.dedicated_host_id
      identity = vm.identity == null ? null : {
        type         = vm.identity.type
        identity_ids = vm.identity.identity_key != null ? concat(vm.identity.identity_ids, [module.managed_identity.identities[vm.identity.identity_key].id]) : vm.identity.identity_ids
      }
    }
  }

  admin_ssh_public_key = var.admin_ssh_public_key

  network_interfaces = module.network_interface.network_interfaces
  resource_groups    = module.resource_group.resource_groups
  common_tags        = local.common_tags
}

# ----------------------------------------------------------
# 14. VNET PEERING (Bidirectional Hub-to-Spoke)
# ----------------------------------------------------------

module "vnet_peering" {
  source = "../../modules/vnet-peering"

  vnet_peerings   = var.vnet_peerings
  remote_vnet_ids = local.vnet_remote_ids

  vnets = merge(
    module.hub_vnet.vnets,
    module.spoke_vnet.vnets
  )
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 15. AZURE FIREWALL POLICY (Premium) — must come BEFORE firewall
# ----------------------------------------------------------

module "firewall_policy" {
  source = "../../modules/azure-firewall-policy"

  firewall_policies                                  = var.firewall_policies
  firewall_policy_network_rule_collection_groups     = var.firewall_policy_network_rule_collection_groups
  firewall_policy_application_rule_collection_groups = var.firewall_policy_application_rule_collection_groups
  firewall_policy_nat_rule_collection_groups         = var.firewall_policy_nat_rule_collection_groups

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 16. AZURE FIREWALL (Hub AzureFirewallSubnet)
# ----------------------------------------------------------
# firewall_policy_id is injected via merge from
# module.firewall_policy output (cannot be in tfvars).

module "firewall" {
  source = "../../modules/firewall"

  firewalls = {
    for key, fw in var.firewalls :
    key => merge(fw, {
      firewall_policy_id = (
        fw.sku_tier == "Premium"
        ? module.firewall_policy.firewall_policies[key].id
        : null
      )
    })
  }

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  public_ips      = module.public_ip.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 17. AZURE BASTION (Hub AzureBastionSubnet)
# ----------------------------------------------------------

module "bastion" {
  source = "../../modules/bastion"

  bastions = var.bastions

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  public_ips      = module.public_ip.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 18. APPLICATION GATEWAY WAF_v2 (Hub snet-hub-agw)
# ----------------------------------------------------------

module "application_gateway" {
  source = "../../modules/application-gateway"

  application_gateways = {
    for key, agw in var.application_gateways :
    key => merge(agw, {
      backend_ip_addresses = [
        module.network_interface.network_interfaces["frontend"].private_ip_address
      ]
    })
  }

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  public_ips      = module.public_ip.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 19. KEY VAULT (Enterprise Security)
# ----------------------------------------------------------

module "key_vault" {
  source = "../../modules/key-vault"

  key_vaults      = var.key_vaults
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 20. PRIVATE ENDPOINTS & PRIVATE DNS
# ----------------------------------------------------------

module "private_access" {
  source = "../../modules/private-endpoint-and-dns"

  private_endpoints           = local.private_endpoints
  private_dns_zones           = var.private_dns_zones
  private_dns_zone_vnet_links = var.private_dns_zone_vnet_links

  resource_groups = module.resource_group.resource_groups
  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  vnets = merge(
    module.hub_vnet.vnets,
    module.spoke_vnet.vnets
  )
  common_tags = local.common_tags
}

# ----------------------------------------------------------
# 21. MONITORING (Log Analytics + Application Insights) — must come BEFORE diagnostics
# ----------------------------------------------------------

module "monitoring" {
  source = "../../modules/monitoring"

  log_analytics_workspace_name               = var.monitoring_log_analytics_workspace_name
  log_analytics_workspace_resource_group_key = var.monitoring_log_analytics_workspace_resource_group_key
  log_analytics_sku                          = var.monitoring_log_analytics_sku
  log_analytics_retention_in_days            = var.monitoring_log_analytics_retention_in_days

  application_insights_name               = var.monitoring_application_insights_name
  application_insights_resource_group_key = var.monitoring_application_insights_resource_group_key
  application_insights_application_type   = var.monitoring_application_insights_application_type
  application_insights_retention_in_days  = var.monitoring_application_insights_retention_in_days

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 22. DIAGNOSTIC SETTINGS (Firewall → Log Analytics)
# ----------------------------------------------------------

module "diagnostics" {
  source = "../../modules/diagnostics"

  log_analytics_workspace_id = module.monitoring.monitoring.log_analytics_workspace.id

  diagnostic_settings = {
    for key, ds in var.diagnostic_settings :
    key => merge(ds, {
      target_resource_id = (
        key == "firewall_diagnostics"
        ? module.firewall.firewalls["hub_fw"].id
        : ds.target_resource_id
      )
    })
  }

  common_tags = local.common_tags
}

# ----------------------------------------------------------
# 23. BACKUP (Recovery Services Vault)
# ----------------------------------------------------------

module "backup" {
  source = "../../modules/backup"

  recovery_services_vault_name               = var.backup_recovery_services_vault_name
  recovery_services_vault_resource_group_key = var.backup_recovery_services_vault_resource_group_key

  backup_policy_name   = var.backup_policy_name
  backup_policy_type   = var.backup_policy_type
  backup_timezone      = var.backup_timezone
  backup_frequency     = var.backup_frequency
  backup_time          = var.backup_time
  backup_weekdays      = var.backup_weekdays
  backup_week_of_month = var.backup_week_of_month
  backup_month         = var.backup_month

  retention_daily_count   = var.backup_retention_daily_count
  retention_weekly_count  = var.backup_retention_weekly_count
  retention_monthly_count = var.backup_retention_monthly_count
  retention_yearly_count  = var.backup_retention_yearly_count

  vm_backup_protection = {
    for key, vm in var.vm_backup_protection :
    key => merge(vm, {
      vm_id = module.linux_vm.virtual_machines[key].id
    })
  }

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 24. POSTGRESQL VM (Self-managed IaaS)
# ----------------------------------------------------------

module "postgresql_vm" {
  source = "../../modules/postgresql-vm"

  postgresql_vms = {
    for key, vm in var.postgresql_vms :
    key => merge(vm, {
      custom_data    = base64encode(templatefile("${path.module}/../../modules/postgresql-vm/cloud-init.tmpl", {}))
      admin_password = var.postgresql_admin_password
    })
  }

  admin_ssh_public_key = var.admin_ssh_public_key
  network_interfaces   = module.network_interface.network_interfaces
  resource_groups      = module.resource_group.resource_groups
  common_tags          = local.common_tags
}

# ----------------------------------------------------------
# 25. RABBITMQ VM (Self-managed IaaS)
# ----------------------------------------------------------

module "rabbitmq_vm" {
  source = "../../modules/rabbitmq-vm"

  rabbitmq_vms = {
    for key, vm in var.rabbitmq_vms :
    key => merge(vm, {
      custom_data    = base64encode(templatefile("${path.module}/../../modules/rabbitmq-vm/cloud-init.tmpl", {}))
      admin_password = var.rabbitmq_admin_password
    })
  }

  admin_ssh_public_key = var.admin_ssh_public_key
  network_interfaces   = module.network_interface.network_interfaces
  resource_groups      = module.resource_group.resource_groups
  common_tags          = local.common_tags
}

# ----------------------------------------------------------
# 26. FRONT DOOR (Global — Azure Front Door Standard/Premium)
# ----------------------------------------------------------
# origin_host_name is injected via merge from AGW public IP
# (cannot be in tfvars because tfvars can't reference module outputs).

module "front_door" {
  source = "../../modules/front-door"

  front_doors = {
    for key, fd in var.front_doors :
    key => merge(fd, {
      origin_host_name = (
        key == "nextops"
        ? module.application_gateway.application_gateways["hub_agw"].frontend_public_ip
        : fd.origin_host_name
      )
    })
  }

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 27. INTERNAL LOAD BALANCER (Optional — multi-instance backend)
# ----------------------------------------------------------

module "load_balancer" {
  source = "../../modules/load-balancer"

  load_balancers = var.load_balancers

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# POSTGRESQL FLEXIBLE SERVER (PaaS — dev)
# ----------------------------------------------------------

module "postgresql_flexible" {
  source = "../../modules/postgresql-flexible"

  postgresql_flexible_servers = {
    for key, srv in var.postgresql_flexible_servers :
    key => merge(srv, {
      administrator_password = var.postgresql_admin_password
    })
  }
  postgresql_databases = var.postgresql_databases

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
  prevent_destroy = var.prevent_destroy
}

# ----------------------------------------------------------
# MYSQL VM (Self-managed IaaS — dev)
# ----------------------------------------------------------

module "mysql_vm" {
  source = "../../modules/mysql-vm"

  mysql_vms = {
    for key, vm in var.mysql_vms :
    key => merge(vm, {
      custom_data    = base64encode(templatefile("${path.module}/../../modules/mysql-vm/cloud-init.tmpl", {}))
      admin_password = var.mysql_admin_password
    })
  }

  admin_ssh_public_key = var.admin_ssh_public_key
  network_interfaces   = module.network_interface.network_interfaces
  resource_groups      = module.resource_group.resource_groups
  common_tags          = local.common_tags
}

# ----------------------------------------------------------
# MYSQL FLEXIBLE SERVER (PaaS — dev)
# ----------------------------------------------------------

module "mysql_flexible" {
  source = "../../modules/mysql-flexible"

  mysql_flexible_servers = {
    for key, srv in var.mysql_flexible_servers :
    key => merge(srv, {
      administrator_password = var.mysql_admin_password
    })
  }
  mysql_databases = var.mysql_databases

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# VM SCALE SET (VMSS — dev)
# ----------------------------------------------------------

module "vmss" {
  source = "../../modules/vmss"

  vmss_scale_sets = {
    for key, vmss in var.vmss_scale_sets :
    key => {
      name                              = vmss.name
      resource_group_key                = vmss.resource_group_key
      subnet_key                        = vmss.subnet_key
      sku                               = vmss.sku
      instances                         = vmss.instances
      upgrade_mode                      = vmss.upgrade_mode
      overprovision                     = vmss.overprovision
      admin_username                    = vmss.admin_username
      admin_password                    = vmss.admin_password
      disable_password_auth             = vmss.disable_password_auth
      ssh_public_key                    = vmss.ssh_public_key
      zones                             = vmss.zones
      automatic_instance_repair_enabled = vmss.automatic_instance_repair_enabled
      boot_diagnostics_enabled          = vmss.boot_diagnostics_enabled
      load_balancer_backend_pool_ids    = vmss.load_balancer_backend_pool_ids
      proximity_placement_group_id      = vmss.proximity_placement_group_key != null ? module.availability.proximity_placement_groups[vmss.proximity_placement_group_key].id : null
      identity = vmss.identity == null ? null : {
        type         = vmss.identity.type
        identity_ids = vmss.identity.identity_key != null ? concat(vmss.identity.identity_ids, [module.managed_identity.identities[vmss.identity.identity_key].id]) : vmss.identity.identity_ids
      }
      data_disks = [
        for disk in vmss.data_disks : {
          name                   = disk.name
          caching                = disk.caching
          create_option          = disk.create_option
          disk_size_gb           = disk.disk_size_gb
          lun                    = disk.lun
          storage_account_type   = disk.storage_account_type
          disk_encryption_set_id = disk.disk_encryption_set_id
        }
      ]
      source_image_reference = vmss.source_image_reference
      os_disk = {
        storage_account_type   = vmss.os_disk.storage_account_type
        caching                = vmss.os_disk.caching
        disk_size_gb           = vmss.os_disk.disk_size_gb
        disk_encryption_set_id = vmss.os_disk.disk_encryption_set_id
      }
      custom_data = vmss.custom_data
    }
  }

  admin_ssh_public_key = var.admin_ssh_public_key

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  resource_groups = module.resource_group.resource_groups
  common_tags     = module.resource_group.resource_groups != null ? local.common_tags : {}
}



# ----------------------------------------------------------
# MANAGED IDENTITY + LEAST-PRIVILEGE RBAC (opt-in)
# ----------------------------------------------------------

module "managed_identity" {
  source = "../../modules/managed-identity"

  identities       = var.user_assigned_identities
  role_assignments = var.role_assignments
  resource_groups  = module.resource_group.resource_groups
  common_tags      = local.common_tags
}

# ----------------------------------------------------------
# AVAILABILITY — Proximity Placement Groups + Availability Sets
# ----------------------------------------------------------

module "availability" {
  source = "../../modules/availability"

  proximity_placement_groups = var.proximity_placement_groups
  availability_sets          = var.availability_sets
  resource_groups            = module.resource_group.resource_groups
  common_tags                = local.common_tags
}

# ----------------------------------------------------------
# KEY VAULT KEYS (opt-in)
# ----------------------------------------------------------

module "key_vault_key" {
  source = "../../modules/key-vault-key"

  key_vault_keys = local.key_vault_keys_resolved
  common_tags    = local.common_tags
}

# ----------------------------------------------------------
# DISK ENCRYPTION SETS (customer-managed keys, opt-in)
# ----------------------------------------------------------

module "disk_encryption_set" {
  source = "../../modules/disk-encryption-set"

  disk_encryption_sets = local.disk_encryption_sets_resolved
  resource_groups      = module.resource_group.resource_groups
  common_tags          = local.common_tags
}

# ----------------------------------------------------------
# WINDOWS VIRTUAL MACHINES (opt-in)
# ----------------------------------------------------------

module "windows_vm" {
  source = "../../modules/windows-vm"

  windows_virtual_machines = local.windows_vms_resolved
  network_interfaces       = module.network_interface.network_interfaces
  resource_groups          = module.resource_group.resource_groups
  common_tags              = local.common_tags
}

# ----------------------------------------------------------
# WINDOWS VM SCALE SETS (opt-in)
# ----------------------------------------------------------

module "windows_vmss" {
  source = "../../modules/windows-vmss"

  windows_vmss_scale_sets = local.windows_vmss_resolved

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# COMPUTE GALLERY (opt-in)
# ----------------------------------------------------------

module "compute_gallery" {
  source = "../../modules/compute-gallery"

  compute_galleries = var.compute_galleries
  resource_groups   = module.resource_group.resource_groups
  common_tags       = local.common_tags
}

# ----------------------------------------------------------
# VM / VMSS EXTENSIONS (opt-in)
# ----------------------------------------------------------

module "vm_extensions" {
  source = "../../modules/vm-extensions"

  vm_extensions   = local.vm_extensions_resolved
  vmss_extensions = local.vmss_extensions_resolved
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# MONITORING DATA COLLECTION RULES + ASSOCIATIONS (opt-in)
# ----------------------------------------------------------

module "monitoring_dcr" {
  source = "../../modules/monitoring-dcr"

  data_collection_rules             = var.data_collection_rules
  data_collection_rule_associations = local.dcr_associations_resolved
  resource_groups                   = module.resource_group.resource_groups
  common_tags                       = local.common_tags
}

# ----------------------------------------------------------
# DISK SNAPSHOTS (opt-in)
# ----------------------------------------------------------

module "disk_snapshot" {
  source = "../../modules/disk-snapshot"

  disk_snapshots  = var.disk_snapshots
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# DEDICATED HOSTS (opt-in, costly)
# ----------------------------------------------------------

module "dedicated_host" {
  source = "../../modules/dedicated-host"

  dedicated_host_groups = var.dedicated_host_groups
  resource_groups       = module.resource_group.resource_groups
  common_tags           = local.common_tags
}

# ----------------------------------------------------------
# GOVERNANCE — AZURE POLICY + RESOURCE GROUP BUDGETS (opt-in)
# ----------------------------------------------------------

module "governance" {
  source = "../../modules/governance"

  policy_definitions     = var.policy_definitions
  policy_assignments     = var.policy_assignments
  resource_group_budgets = var.resource_group_budgets
  resource_groups        = module.resource_group.resource_groups
}
