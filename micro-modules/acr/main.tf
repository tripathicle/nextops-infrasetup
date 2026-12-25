# Reusable Azure Container Registry module. Admin user is disabled by default
# (use managed identity/Entra ID); Premium SKU enables geo-replication/private.

resource "azurerm_container_registry" "this" {
  for_each = var.container_registries

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  sku                           = each.value.sku
  admin_enabled                 = each.value.admin_enabled
  zone_redundancy_enabled       = each.value.zone_redundancy_enabled
  data_endpoint_enabled         = each.value.data_endpoint_enabled
  export_policy_enabled         = each.value.export_policy_enabled
  public_network_access_enabled = each.value.public_network_access_enabled
  network_rule_set = each.value.network_rule_set == null ? null : [{
    default_action = upper(each.value.network_rule_set.default_action)
    ip_rule = [
      for rule in each.value.network_rule_set.ip_rule : {
        action   = upper(rule.action)
        ip_range = rule.ip_rule
      }
    ]
  }]

  dynamic "georeplications" {
    for_each = each.value.georeplications
    content {
      location                        = georeplications.value.location
      zone_redundancy_enabled         = georeplications.value.zone_redundancy_enabled
      global_endpoint_routing_enabled = georeplications.value.global_endpoint_routing_enabled
    }
  }

  identity {
    type         = each.value.identity.type
    identity_ids = each.value.identity.type == "UserAssigned" ? each.value.identity.identity_ids : null
  }

  tags = merge(var.common_tags, each.value.tags)

  lifecycle {
    precondition {
      condition     = can(regex("^[a-zA-Z0-9]{5,50}$", each.value.name))
      error_message = "ACR name must be 5-50 alphanumeric characters."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = contains(["Basic", "Standard", "Premium"], each.value.sku)
      error_message = "ACR sku must be Basic, Standard or Premium."
    }
    precondition {
      condition     = each.value.admin_enabled == false
      error_message = "admin_enabled must be false; use managed identity/Entra ID."
    }
    precondition {
      condition     = each.value.sku == "Premium" || (!each.value.zone_redundancy_enabled && length(each.value.georeplications) == 0)
      error_message = "zone_redundancy_enabled and georeplications require Premium sku."
    }
    precondition {
      condition     = each.value.sku == "Premium" || each.value.network_rule_set == null
      error_message = "network_rule_set requires Premium sku."
    }
  }
}
