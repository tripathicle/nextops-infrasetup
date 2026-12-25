# Reusable Azure Service Bus module: namespaces, queues, topics,
# subscriptions and optional geo-disaster recovery aliases.

resource "azurerm_servicebus_namespace" "this" {
  for_each = var.servicebus_namespaces

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  sku                           = each.value.sku
  capacity                      = each.value.capacity
  premium_messaging_partitions  = each.value.premium_messaging_partitions
  local_auth_enabled            = each.value.local_auth_enabled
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
      error_message = "Service Bus sku must be Basic, Standard or Premium."
    }
    precondition {
      condition     = each.value.local_auth_enabled == false
      error_message = "local_auth_enabled must be false; use Microsoft Entra ID authentication."
    }
    precondition {
      condition     = each.value.public_network_access_enabled == false
      error_message = "public_network_access_enabled must be false (private access only)."
    }
    precondition {
      condition     = each.value.sku != "Premium" || each.value.capacity == null || contains([1, 2, 4, 8, 16], each.value.capacity)
      error_message = "Premium Service Bus capacity must be 1, 2, 4, 8 or 16."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_servicebus_queue" "this" {
  for_each = var.servicebus_queues

  name                                 = each.value.name
  namespace_id                         = azurerm_servicebus_namespace.this[each.value.namespace_key].id
  max_delivery_count                   = each.value.max_delivery_count
  max_size_in_megabytes                = each.value.max_size_in_megabytes
  max_message_size_in_kilobytes        = each.value.max_message_size_in_kilobytes
  dead_lettering_on_message_expiration = each.value.dead_lettering_on_message_expiration
  partitioning_enabled                 = each.value.partitioning_enabled
  requires_duplicate_detection         = each.value.requires_duplicate_detection
  requires_session                     = each.value.requires_session
  status                               = each.value.status
  default_message_ttl                  = each.value.default_message_ttl
  lock_duration                        = each.value.lock_duration
  auto_delete_on_idle                  = each.value.auto_delete_on_idle

  lifecycle {
    precondition {
      condition     = contains(keys(var.servicebus_namespaces), each.value.namespace_key)
      error_message = "namespace_key '${each.value.namespace_key}' does not exist."
    }
    precondition {
      condition     = contains(["Active", "Disabled", "SendDisabled", "ReceiveDisabled"], each.value.status)
      error_message = "queue status must be Active, Disabled, SendDisabled or ReceiveDisabled."
    }
  }
}

resource "azurerm_servicebus_topic" "this" {
  for_each = var.servicebus_topics

  name                          = each.value.name
  namespace_id                  = azurerm_servicebus_namespace.this[each.value.namespace_key].id
  max_size_in_megabytes         = each.value.max_size_in_megabytes
  max_message_size_in_kilobytes = each.value.max_message_size_in_kilobytes
  partitioning_enabled          = each.value.partitioning_enabled
  status                        = each.value.status
  default_message_ttl           = each.value.default_message_ttl
  auto_delete_on_idle           = each.value.auto_delete_on_idle
  support_ordering              = each.value.support_ordering

  lifecycle {
    precondition {
      condition     = contains(keys(var.servicebus_namespaces), each.value.namespace_key)
      error_message = "namespace_key '${each.value.namespace_key}' does not exist."
    }
  }
}

resource "azurerm_servicebus_subscription" "this" {
  for_each = var.servicebus_subscriptions

  name                                      = each.value.name
  topic_id                                  = azurerm_servicebus_topic.this[each.value.topic_key].id
  max_delivery_count                        = each.value.max_delivery_count
  dead_lettering_on_message_expiration      = each.value.dead_lettering_on_message_expiration
  dead_lettering_on_filter_evaluation_error = each.value.dead_lettering_on_filter_evaluation_error
  default_message_ttl                       = each.value.default_message_ttl
  lock_duration                             = each.value.lock_duration
  requires_session                          = each.value.requires_session
  status                                    = each.value.status

  lifecycle {
    precondition {
      condition     = contains(keys(var.servicebus_topics), each.value.topic_key)
      error_message = "topic_key '${each.value.topic_key}' does not exist."
    }
    precondition {
      condition     = each.value.max_delivery_count >= 1
      error_message = "max_delivery_count must be at least 1."
    }
  }
}

resource "azurerm_servicebus_namespace_disaster_recovery_config" "this" {
  for_each = var.servicebus_disaster_recovery_configs

  name                 = each.value.name
  primary_namespace_id = azurerm_servicebus_namespace.this[each.value.primary_namespace_key].id
  partner_namespace_id = azurerm_servicebus_namespace.this[each.value.partner_namespace_key].id

  lifecycle {
    precondition {
      condition     = contains(keys(var.servicebus_namespaces), each.value.primary_namespace_key)
      error_message = "primary_namespace_key does not exist."
    }
    precondition {
      condition     = contains(keys(var.servicebus_namespaces), each.value.partner_namespace_key)
      error_message = "partner_namespace_key does not exist."
    }
  }
}
