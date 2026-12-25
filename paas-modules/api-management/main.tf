# Reusable Azure API Management module (instance-level).
# Private/network-isolated configurations are opt-in; public access defaults off.

resource "azurerm_api_management" "this" {
  for_each = var.api_management_services

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  publisher_name                = each.value.publisher_name
  publisher_email               = each.value.publisher_email
  sku_name                      = each.value.sku_name
  min_api_version               = each.value.min_api_version
  public_network_access_enabled = each.value.public_network_access_enabled
  virtual_network_type          = each.value.virtual_network_type
  zones                         = length(each.value.zones) > 0 ? each.value.zones : null

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.type == "UserAssigned" ? identity.value.identity_ids : null
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = contains(["None", "External", "Internal"], each.value.virtual_network_type)
      error_message = "virtual_network_type must be None, External or Internal."
    }
    precondition {
      condition     = each.value.public_network_access_enabled == false || each.value.virtual_network_type == "External" || each.value.virtual_network_type == "None"
      error_message = "Public network access is incompatible with Internal API Management VNet injection."
    }
  }
}
