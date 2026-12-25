variable "eventhub_namespaces" {
  description = "Map of Event Hubs namespace key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    sku                           = string
    capacity                      = optional(number, 1)
    auto_inflate_enabled          = optional(bool, false)
    maximum_throughput_units      = optional(number, null)
    local_authentication_enabled  = optional(bool, false)
    public_network_access_enabled = optional(bool, false)
    minimum_tls_version           = optional(string, "1.2")
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "eventhubs" {
  description = "Map of Event Hub key -> configuration."
  type = map(object({
    name              = string
    namespace_key     = string
    partition_count   = number
    message_retention = optional(number, 1)
    status            = optional(string, "Active")
  }))
  default = {}
}

variable "eventhub_consumer_groups" {
  description = "Map of Event Hub consumer group key -> configuration."
  type = map(object({
    name          = string
    eventhub_key  = string
    user_metadata = optional(string, null)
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

