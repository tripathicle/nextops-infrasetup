output "eventgrid_topics" {
  description = "Map of Event Grid topic key -> { id, name, endpoint }."
  value = {
    for key, topic in azurerm_eventgrid_topic.this : key => {
      id       = topic.id
      name     = topic.name
      endpoint = topic.endpoint
    }
  }
}

output "eventgrid_event_subscriptions" {
  description = "Map of event subscription key -> { id, name, topic_key }."
  value = {
    for key, sub in azurerm_eventgrid_event_subscription.this : key => {
      id        = sub.id
      name      = sub.name
      topic_key = var.eventgrid_event_subscriptions[key].topic_key
    }
  }
}
