# ============================================================
# NETWORKING TESTS — VNet, Subnet, NSG, UDR, Peering (dev)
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
# Positive: default Hub & Spoke network is valid
# ----------------------------------------------------------

run "default_vnets_have_hub_and_spoke" {
  command = plan

  assert {
    condition = (
      contains(keys(var.vnets), "hub") &&
      contains(keys(var.vnets), "spoke") &&
      alltrue([for k, v in var.vnets : length(v.address_space) > 0])
    )
    error_message = "vnets must define hub and spoke with non-empty address spaces."
  }
}

run "default_subnets_have_valid_cidrs" {
  command = plan

  assert {
    condition = alltrue([
      for key, subnet in var.subnets :
      alltrue([for cidr in subnet.address_prefixes : can(cidrhost(cidr, 0))])
    ])
    error_message = "All subnet address prefixes must be valid CIDRs."
  }
}

run "default_public_ips_are_static_standard" {
  command = plan

  assert {
    condition = alltrue([
      for key, pip in var.public_ips :
      contains(["Standard", "StandardV2"], pip.sku) && pip.allocation_method == "Static"
    ])
    error_message = "Public IPs must be Standard/StandardV2 with Static allocation."
  }
}

run "default_forced_tunnel_udr_present" {
  command = plan

  assert {
    condition = (
      contains(keys(var.route_tables), "spoke_forced_tunnel") &&
      var.route_tables["spoke_forced_tunnel"].bgp_route_propagation_enabled == false &&
      contains(keys(var.route_tables["spoke_forced_tunnel"].routes), "default_through_firewall") &&
      var.route_tables["spoke_forced_tunnel"].routes["default_through_firewall"].next_hop_type == "VirtualAppliance"
    )
    error_message = "Spoke UDR must force 0.0.0.0/0 via VirtualAppliance with BGP propagation disabled."
  }
}

run "default_spoke_vms_have_no_public_ip" {
  command = plan

  assert {
    condition = alltrue([
      for key, nic in var.network_interfaces :
      try(nic.ip_configuration.public_ip_key, "") == ""
    ])
    error_message = "Workload NICs must not attach public IPs; Bastion is the only admin path."
  }
}

# ----------------------------------------------------------
# Negative: invalid networking is rejected
# ----------------------------------------------------------

run "vnets_missing_spoke_rejected" {
  command = plan

  variables {
    vnets = {
      hub = { name = "nextops-dev-hub-vnet", resource_group_key = "hub", address_space = ["10.0.0.0/16"] }
    }
  }

  expect_failures = [var.vnets]
}

run "vnets_invalid_cidr_rejected" {
  command = plan

  variables {
    vnets = {
      hub   = { name = "nextops-dev-hub-vnet", resource_group_key = "hub", address_space = ["not-a-cidr"] }
      spoke = { name = "nextops-dev-spoke-vnet", resource_group_key = "spoke", address_space = ["10.10.0.0/16"] }
    }
  }

  expect_failures = [var.vnets]
}

run "subnets_invalid_cidr_rejected" {
  command = plan

  variables {
    subnets = {
      hub_firewall = {
        name               = "AzureFirewallSubnet"
        vnet_key           = "hub"
        resource_group_key = "hub"
        address_prefixes   = ["10.0.1.0/33"]
      }
      spoke_frontend = {
        name               = "snet-frontend"
        vnet_key           = "spoke"
        resource_group_key = "spoke"
        address_prefixes   = ["10.10.1.0/24"]
      }
    }
  }

  expect_failures = [var.subnets]
}

run "subnets_invalid_endpoint_policy_rejected" {
  command = plan

  variables {
    subnets = {
      hub_firewall = {
        name                              = "AzureFirewallSubnet"
        vnet_key                          = "hub"
        resource_group_key                = "hub"
        address_prefixes                  = ["10.0.1.0/24"]
        private_endpoint_network_policies = "InvalidPolicy"
      }
      spoke_frontend = {
        name               = "snet-frontend"
        vnet_key           = "spoke"
        resource_group_key = "spoke"
        address_prefixes   = ["10.10.1.0/24"]
      }
    }
  }

  expect_failures = [var.subnets]
}

run "public_ip_dynamic_allocation_rejected" {
  command = plan

  variables {
    public_ips = {
      agw = {
        name               = "nextops-dev-pip-hub-agw"
        resource_group_key = "hub"
        allocation_method  = "Dynamic"
        sku                = "Standard"
        zones              = ["1", "2", "3"]
      }
    }
  }

  expect_failures = [var.public_ips]
}

run "public_ip_basic_sku_rejected" {
  command = plan

  variables {
    public_ips = {
      agw = {
        name               = "nextops-dev-pip-hub-agw"
        resource_group_key = "hub"
        allocation_method  = "Static"
        sku                = "Basic"
        zones              = ["1", "2", "3"]
      }
    }
  }

  expect_failures = [var.public_ips]
}

run "empty_nsg_rejected" {
  command = plan

  variables {
    network_security_groups = {}
  }

  expect_failures = [var.network_security_groups]
}

run "empty_nsg_associations_rejected" {
  command = plan

  variables {
    nsg_associations = {}
  }

  expect_failures = [var.nsg_associations]
}

run "empty_route_tables_rejected" {
  command = plan

  variables {
    route_tables = {}
  }

  expect_failures = [var.route_tables]
}

run "empty_route_table_associations_rejected" {
  command = plan

  variables {
    route_table_associations = {}
  }

  expect_failures = [var.route_table_associations]
}

run "vnet_peering_self_rejected" {
  command = plan

  variables {
    vnet_peerings = {
      self_peer = {
        name                           = "self-peering"
        source_vnet_key                = "hub"
        source_vnet_resource_group_key = "hub"
        remote_vnet_key                = "hub"
      }
    }
  }

  expect_failures = [var.vnet_peerings]
}

run "empty_vnet_peerings_rejected" {
  command = plan

  variables {
    vnet_peerings = {}
  }

  expect_failures = [var.vnet_peerings]
}

run "empty_network_interfaces_rejected" {
  command = plan

  variables {
    network_interfaces = {}
  }

  expect_failures = [var.network_interfaces]
}
