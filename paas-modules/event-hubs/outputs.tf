output "eventhub_namespaces" {
  description = "Map of Event Hubs namespace key -> { id, name }."
  value = {
    for key, ns in azurerm_eventhub_namespace.this : key => {
      id   = ns.id
      name = ns.name
    }
  }
}

output "eventhubs" {
  description = "Map of Event Hub key -> { id, name, namespace_key }."
  value = {
    for key, hub in azurerm_eventhub.this : key => {
      id            = hub.id
      name          = hub.name
      namespace_key = var.eventhubs[key].namespace_key
    }
  }
}

output "eventhub_consumer_groups" {
  description = "Map of consumer group key -> { id, name, eventhub_key }."
  value = {
    for key, cg in azurerm_eventhub_consumer_group.this : key => {
      id           = cg.id
      name         = cg.name
      eventhub_key = var.eventhub_consumer_groups[key].eventhub_key
    }
  }
}
