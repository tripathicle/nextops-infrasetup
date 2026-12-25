# Reusable Azure Event Hubs module: namespaces, hubs and consumer groups.

resource "azurerm_eventhub_namespace" "this" {
  for_each = var.eventhub_namespaces

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  sku                           = each.value.sku
  capacity                      = each.value.capacity
  auto_inflate_enabled          = each.value.auto_inflate_enabled
  maximum_throughput_units      = each.value.maximum_throughput_units
  local_authentication_enabled  = each.value.local_authentication_enabled
  public_network_access_enabled = each.value.public_network_access_enabled
  minimum_tls_version           = each.value.minimum_tls_version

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
      condition     = contains(["Basic", "Standard", "Premium"], each.value.sku)
      error_message = "Event Hubs sku must be Basic, Standard or Premium."
    }
    precondition {
      condition     = each.value.local_authentication_enabled == false
      error_message = "local_authentication_enabled must be false; use Entra ID/managed identity."
    }
    precondition {
      condition     = each.value.public_network_access_enabled == false
      error_message = "public_network_access_enabled must be false (private access only)."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_eventhub" "this" {
  for_each = var.eventhubs

  name              = each.value.name
  namespace_id      = azurerm_eventhub_namespace.this[each.value.namespace_key].id
  partition_count   = each.value.partition_count
  message_retention = each.value.message_retention
  status            = each.value.status

  lifecycle {
    precondition {
      condition     = contains(keys(var.eventhub_namespaces), each.value.namespace_key)
      error_message = "namespace_key '${each.value.namespace_key}' does not exist."
    }
    precondition {
      condition     = each.value.partition_count >= 1
      error_message = "partition_count must be at least 1."
    }
  }
}

resource "azurerm_eventhub_consumer_group" "this" {
  for_each = var.eventhub_consumer_groups

  name                = each.value.name
  namespace_name      = azurerm_eventhub_namespace.this[var.eventhubs[each.value.eventhub_key].namespace_key].name
  eventhub_name       = azurerm_eventhub.this[each.value.eventhub_key].name
  resource_group_name = var.resource_groups[var.eventhub_namespaces[var.eventhubs[each.value.eventhub_key].namespace_key].resource_group_key].name
  user_metadata       = each.value.user_metadata

  lifecycle {
    precondition {
      condition     = contains(keys(var.eventhubs), each.value.eventhub_key)
      error_message = "eventhub_key '${each.value.eventhub_key}' does not exist."
    }
  }
}

