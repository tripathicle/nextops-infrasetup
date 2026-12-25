# Reusable Event Grid module: custom topics and event subscriptions.

resource "azurerm_eventgrid_topic" "this" {
  for_each = var.eventgrid_topics

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  local_auth_enabled            = each.value.local_auth_enabled
  public_network_access_enabled = each.value.public_network_access_enabled
  minimum_tls_version           = each.value.minimum_tls_version
  input_schema                  = each.value.input_schema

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
      condition     = each.value.local_auth_enabled == false
      error_message = "local_auth_enabled must be false; use managed identity/RBAC."
    }
    precondition {
      condition     = each.value.public_network_access_enabled == false
      error_message = "public_network_access_enabled must be false (private access only)."
    }
  }
}

resource "azurerm_eventgrid_event_subscription" "this" {
  for_each = var.eventgrid_event_subscriptions

  name                  = each.value.name
  scope                 = azurerm_eventgrid_topic.this[each.value.topic_key].id
  included_event_types  = each.value.included_event_types
  event_delivery_schema = each.value.event_delivery_schema
  service_bus_queue_id  = each.value.service_bus_queue_id
  eventhub_id           = each.value.eventhub_id

  dynamic "webhook_endpoint" {
    for_each = each.value.webhook_url == null ? [] : [each.value.webhook_url]
    content {
      url = webhook_endpoint.value
    }
  }

  dynamic "azure_function_endpoint" {
    for_each = each.value.function_id == null ? [] : [each.value.function_id]
    content {
      function_id = azure_function_endpoint.value
    }
  }

  dynamic "storage_queue_endpoint" {
    for_each = each.value.storage_queue_endpoint == null ? [] : [each.value.storage_queue_endpoint]
    content {
      storage_account_id = storage_queue_endpoint.value.storage_account_id
      queue_name         = storage_queue_endpoint.value.queue_name
    }
  }

  dynamic "retry_policy" {
    for_each = each.value.retry_policy == null ? [] : [each.value.retry_policy]
    content {
      event_time_to_live    = retry_policy.value.event_time_to_live
      max_delivery_attempts = retry_policy.value.max_delivery_attempts
    }
  }

  lifecycle {
    precondition {
      condition     = contains(keys(var.eventgrid_topics), each.value.topic_key)
      error_message = "topic_key '${each.value.topic_key}' does not exist."
    }
    precondition {
      condition = (
        (each.value.webhook_url != null ? 1 : 0) +
        (each.value.function_id != null ? 1 : 0) +
        (each.value.service_bus_queue_id != null ? 1 : 0) +
        (each.value.eventhub_id != null ? 1 : 0) +
        (each.value.storage_queue_endpoint != null ? 1 : 0)
      ) == 1
      error_message = "Exactly one Event Grid subscription endpoint must be configured."
    }
  }
}
