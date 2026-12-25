output "servicebus_namespaces" {
  description = "Map of namespace key -> { id, name, endpoint }."
  value = {
    for key, ns in azurerm_servicebus_namespace.this : key => {
      id       = ns.id
      name     = ns.name
      endpoint = ns.endpoint
    }
  }
}

output "servicebus_queues" {
  description = "Map of queue key -> { id, name, namespace_key }."
  value = {
    for key, q in azurerm_servicebus_queue.this : key => {
      id            = q.id
      name          = q.name
      namespace_key = var.servicebus_queues[key].namespace_key
    }
  }
}

output "servicebus_topics" {
  description = "Map of topic key -> { id, name, namespace_key }."
  value = {
    for key, t in azurerm_servicebus_topic.this : key => {
      id            = t.id
      name          = t.name
      namespace_key = var.servicebus_topics[key].namespace_key
    }
  }
}

output "servicebus_subscriptions" {
  description = "Map of subscription key -> { id, name, topic_key }."
  value = {
    for key, s in azurerm_servicebus_subscription.this : key => {
      id        = s.id
      name      = s.name
      topic_key = var.servicebus_subscriptions[key].topic_key
    }
  }
}

output "servicebus_disaster_recovery_configs" {
  description = "Map of geo-DR config key -> { id, name }."
  value = {
    for key, c in azurerm_servicebus_namespace_disaster_recovery_config.this : key => {
      id   = c.id
      name = c.name
    }
  }
}
