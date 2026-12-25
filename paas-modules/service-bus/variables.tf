variable "servicebus_namespaces" {
  description = "Map of Service Bus namespace key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    sku                           = string
    capacity                      = optional(number, null)
    premium_messaging_partitions  = optional(number, null)
    local_auth_enabled            = optional(bool, false)
    public_network_access_enabled = optional(bool, false)
    minimum_tls_version           = optional(string, "1.2")
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "servicebus_queues" {
  description = "Map of Service Bus queue key -> configuration."
  type = map(object({
    name                                 = string
    namespace_key                        = string
    max_delivery_count                   = optional(number, 10)
    max_size_in_megabytes                = optional(number, 1024)
    max_message_size_in_kilobytes        = optional(number, null)
    dead_lettering_on_message_expiration = optional(bool, true)
    partitioning_enabled                 = optional(bool, false)
    requires_duplicate_detection         = optional(bool, false)
    requires_session                     = optional(bool, false)
    status                               = optional(string, "Active")
    default_message_ttl                  = optional(string, "P14D")
    lock_duration                        = optional(string, "PT1M")
    auto_delete_on_idle                  = optional(string, null)
  }))
  default = {}
}

variable "servicebus_topics" {
  description = "Map of Service Bus topic key -> configuration."
  type = map(object({
    name                          = string
    namespace_key                 = string
    max_size_in_megabytes         = optional(number, 1024)
    max_message_size_in_kilobytes = optional(number, null)
    partitioning_enabled          = optional(bool, false)
    status                        = optional(string, "Active")
    default_message_ttl           = optional(string, "P14D")
    auto_delete_on_idle           = optional(string, null)
    support_ordering              = optional(bool, false)
  }))
  default = {}
}

variable "servicebus_subscriptions" {
  description = "Map of Service Bus subscription key -> configuration."
  type = map(object({
    name                                      = string
    topic_key                                 = string
    max_delivery_count                        = number
    dead_lettering_on_message_expiration      = optional(bool, true)
    dead_lettering_on_filter_evaluation_error = optional(bool, true)
    default_message_ttl                       = optional(string, "P14D")
    lock_duration                             = optional(string, "PT1M")
    requires_session                          = optional(bool, false)
    status                                    = optional(string, "Active")
  }))
  default = {}
}

variable "servicebus_disaster_recovery_configs" {
  description = "Map of Service Bus geo-DR alias config key -> configuration."
  type = map(object({
    name                  = string
    primary_namespace_key = string
    partner_namespace_key = string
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
