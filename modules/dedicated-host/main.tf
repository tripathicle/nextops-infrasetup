# ============================================================
# DEDICATED HOST MODULE — AzureRM 5.16.0
# ============================================================
# Dedicated Host Groups and their Dedicated Hosts.
# Expensive: create only when explicitly configured.
# ============================================================

locals {
  hosts = flatten([
    for group_key, group in var.dedicated_host_groups : [
      for host in group.hosts : merge(host, {
        group_key          = group_key
        resource_group_key = group.resource_group_key
      })
    ]
  ])

  hosts_map = {
    for host in local.hosts : "${host.group_key}::${host.name}" => host
  }
}

resource "azurerm_dedicated_host_group" "this" {
  for_each = var.dedicated_host_groups

  name                        = each.value.name
  resource_group_name         = var.resource_groups[each.value.resource_group_key].name
  location                    = var.resource_groups[each.value.resource_group_key].location
  platform_fault_domain_count = each.value.platform_fault_domain_count
  automatic_placement_enabled = each.value.automatic_placement_enabled
  zone                        = each.value.zone
  tags                        = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Dedicated Host Group name must not be empty."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = each.value.platform_fault_domain_count >= 1 && each.value.platform_fault_domain_count <= 5
      error_message = "platform_fault_domain_count must be between 1 and 5."
    }

    precondition {
      condition     = each.value.zone == null || contains(["1", "2", "3"], each.value.zone)
      error_message = "zone must be '1', '2' or '3'."
    }
  }
}

resource "azurerm_dedicated_host" "this" {
  for_each = local.hosts_map

  name                    = each.value.name
  dedicated_host_group_id = azurerm_dedicated_host_group.this[each.value.group_key].id
  location                = var.resource_groups[each.value.resource_group_key].location
  sku_name                = each.value.sku_name
  platform_fault_domain   = each.value.platform_fault_domain
  auto_replace_on_failure = each.value.auto_replace_on_failure
  license_type            = each.value.license_type
  tags                    = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.sku_name)) > 0
      error_message = "Dedicated Host sku_name must not be empty."
    }

    precondition {
      condition     = each.value.platform_fault_domain >= 0
      error_message = "Dedicated Host platform_fault_domain must be non-negative."
    }
  }
}
