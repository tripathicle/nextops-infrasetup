# ============================================================
# PARENT MAIN — stage (Minimal Cost with PostgreSQL)
# ============================================================

# ----------------------------------------------------------
# 1. RESOURCE GROUP
# ----------------------------------------------------------

module "resource_group" {
  source = "../../modules/resource-group"

  resource_groups = var.resource_groups
  common_tags     = local.common_tags
  prevent_destroy = var.prevent_destroy
}

# ----------------------------------------------------------
# 2. VNET (Stage)
# ----------------------------------------------------------

module "stage_vnet" {
  source = "../../modules/vnet"

  vnets = local.stage_vnets

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 3. SUBNETS (Stage)
# ----------------------------------------------------------

module "stage_subnets" {
  source = "../../modules/subnet"

  subnets = local.stage_subnets

  vnets           = module.stage_vnet.vnets
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 4. NSG (Stage)
# ----------------------------------------------------------

module "nsg" {
  source = "../../modules/nsg"

  network_security_groups = var.network_security_groups
  resource_groups         = module.resource_group.resource_groups
  common_tags             = local.common_tags
}

# ----------------------------------------------------------
# 5. NSG ASSOCIATIONS (Stage)
# ----------------------------------------------------------

module "nsg_association" {
  source = "../../modules/nsg-association"

  nsg_associations = var.nsg_associations

  subnets                 = module.stage_subnets.subnets
  network_security_groups = module.nsg.network_security_groups
}

# ----------------------------------------------------------
# 6. NETWORK INTERFACES (Stage — includes postgresql)
# ----------------------------------------------------------

module "network_interface" {
  source = "../../modules/network-interface"

  network_interfaces = var.network_interfaces

  resource_groups = module.resource_group.resource_groups
  subnets         = module.stage_subnets.subnets
  public_ips      = {}
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 7. POSTGRESQL VM (Stage — minimal)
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
# 8. LINUX VMs (Stage — frontend + backend)
# ----------------------------------------------------------

module "linux_vm" {
  source = "../../modules/linux-vm"

  virtual_machines = {
    for key, vm in var.virtual_machines :
    key => merge(vm, {
      custom_data = (
        key == "frontend"
        ? base64encode(templatefile("${path.module}/../../modules/linux-vm/cloud-init-frontend.tmpl", {}))
        : key == "backend"
        ? base64encode(templatefile("${path.module}/../../modules/linux-vm/cloud-init-backend.tmpl", {}))
        : try(vm.custom_data, "")
      )
    })
  }

  admin_ssh_public_key = var.admin_ssh_public_key
  network_interfaces   = module.network_interface.network_interfaces
  resource_groups      = module.resource_group.resource_groups
  common_tags          = local.common_tags
}