variable "eventgrid_topics" {
  description = "Map of Event Grid custom topic key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    local_auth_enabled            = optional(bool, false)
    public_network_access_enabled = optional(bool, false)
    minimum_tls_version           = optional(string, "1.2")
    input_schema                  = optional(string, "EventGridSchema")
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "eventgrid_event_subscriptions" {
  description = "Map of Event Grid event subscription key -> configuration."
  type = map(object({
    name                  = string
    topic_key             = string
    included_event_types  = optional(list(string), [])
    event_delivery_schema = optional(string, "EventGridSchema")
    webhook_url           = optional(string, null)
    function_id           = optional(string, null)
    service_bus_queue_id  = optional(string, null)
    eventhub_id           = optional(string, null)
    storage_queue_endpoint = optional(object({
      storage_account_id = string
      queue_name         = string
    }), null)
    retry_policy = optional(object({
      event_time_to_live    = optional(string, "PT24H")
      max_delivery_attempts = optional(number, 30)
    }), null)
  }))
  default = {}
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}
