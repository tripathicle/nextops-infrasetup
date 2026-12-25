# ============================================================
# MONITORING DATA COLLECTION RULE MODULE — INPUT VARIABLES
# ============================================================

variable "data_collection_rules" {
  description = "Map of DCR key -> configuration."
  type = map(object({
    name                        = string
    resource_group_key          = string
    data_collection_endpoint_id = optional(string, null)
    description                 = optional(string, null)
    kind                        = optional(string, "Linux")
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    destinations = object({
      log_analytics = optional(list(object({
        name                  = string
        workspace_resource_id = string
      })), [])
      azure_monitor_metrics      = optional(bool, false)
      azure_monitor_metrics_name = optional(string, "metrics")
    })
    data_flows = list(object({
      streams            = list(string)
      destinations       = list(string)
      built_in_transform = optional(string, null)
      output_stream      = optional(string, null)
      transform_kql      = optional(string, null)
    }))
    data_sources = optional(object({
      performance_counters = optional(list(object({
        name                          = string
        streams                       = list(string)
        sampling_frequency_in_seconds = number
        counter_specifiers            = list(string)
      })), [])
      syslog = optional(list(object({
        name           = string
        streams        = list(string)
        facility_names = list(string)
        log_levels     = list(string)
      })), [])
      windows_event_logs = optional(list(object({
        name           = string
        streams        = list(string)
        x_path_queries = list(string)
      })), [])
      extensions = optional(list(object({
        name               = string
        streams            = list(string)
        extension_name     = string
        extension_json     = optional(string, null)
        input_data_sources = optional(list(string), [])
      })), [])
    }), {})
  }))
  default = {}
}

variable "data_collection_rule_associations" {
  description = "Map of association key -> target resource and DCR configuration."
  type = map(object({
    name                        = string
    target_resource_id          = string
    data_collection_rule_key    = optional(string, null)
    data_collection_endpoint_id = optional(string, null)
    description                 = optional(string, null)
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
