# Reusable Private DNS zones and VNet links for PaaS private endpoints.

resource "azurerm_private_dns_zone" "this" {
  for_each = var.private_dns_zones

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  tags                = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = can(regex("^[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$", each.value.name))
      error_message = "Private DNS zone name must be a valid DNS name."
    }
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = var.private_dns_zone_vnet_links

  name                 = "${each.key}-link"
  private_dns_zone_id  = azurerm_private_dns_zone.this[each.value.dns_zone_key].id
  virtual_network_id   = each.value.vnet_id
  registration_enabled = each.value.registration_enabled
  tags                 = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.private_dns_zones), each.value.dns_zone_key)
      error_message = "dns_zone_key '${each.value.dns_zone_key}' does not exist."
    }
    precondition {
      condition     = can(regex("^/subscriptions/", each.value.vnet_id))
      error_message = "vnet_id must be a valid Azure resource ID."
    }
  }
}
