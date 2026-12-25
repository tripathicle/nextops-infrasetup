# Reusable Private Endpoint module for PaaS services.

resource "azurerm_private_endpoint" "this" {
  for_each = var.private_endpoints

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  subnet_id           = each.value.subnet_id
  tags                = var.common_tags

  private_service_connection {
    name                           = "${each.key}-psc"
    private_connection_resource_id = each.value.private_connection_resource_id
    subresource_names              = each.value.subresource_names
    is_manual_connection           = each.value.is_manual_connection
  }

  dynamic "private_dns_zone_group" {
    for_each = length(each.value.private_dns_zone_ids) > 0 ? [each.value.private_dns_zone_ids] : []
    content {
      name                 = each.value.dns_zone_group_name
      private_dns_zone_ids = private_dns_zone_group.value
    }
  }

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = can(regex("^/subscriptions/", each.value.subnet_id))
      error_message = "subnet_id must be a valid Azure resource ID."
    }
    precondition {
      condition     = can(regex("^/subscriptions/", each.value.private_connection_resource_id))
      error_message = "private_connection_resource_id must be a valid Azure resource ID."
    }
    precondition {
      condition     = length(each.value.subresource_names) > 0
      error_message = "At least one subresource_name is required."
    }
    precondition {
      condition     = each.value.is_manual_connection == false
      error_message = "is_manual_connection must be false for in-subscription private endpoints."
    }
  }
}
