# ============================================================
# MONITORING DATA COLLECTION RULE MODULE — AzureRM 5.16.0
# ============================================================
# Data Collection Rules for Azure Monitor Agent, plus DCR
# associations to VMs/VMSS.
# ============================================================

resource "azurerm_monitor_data_collection_rule" "this" {
  for_each = var.data_collection_rules

  name                        = each.value.name
  resource_group_name         = var.resource_groups[each.value.resource_group_key].name
  location                    = var.resource_groups[each.value.resource_group_key].location
  data_collection_endpoint_id = each.value.data_collection_endpoint_id
  description                 = each.value.description
  kind                        = each.value.kind
  tags                        = var.common_tags

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.type == "UserAssigned" ? identity.value.identity_ids : null
    }
  }

  destinations {
    dynamic "log_analytics" {
      for_each = each.value.destinations.log_analytics
      content {
        name                  = log_analytics.value.name
        workspace_resource_id = log_analytics.value.workspace_resource_id
      }
    }

    dynamic "azure_monitor_metrics" {
      for_each = each.value.destinations.azure_monitor_metrics ? [1] : []
      content {
        name = each.value.destinations.azure_monitor_metrics_name
      }
    }
  }

  dynamic "data_flow" {
    for_each = each.value.data_flows
    content {
      streams            = data_flow.value.streams
      destinations       = data_flow.value.destinations
      built_in_transform = data_flow.value.built_in_transform
      output_stream      = data_flow.value.output_stream
      transform_kql      = data_flow.value.transform_kql
    }
  }

  dynamic "data_sources" {
    for_each = (
      length(each.value.data_sources.performance_counters) > 0 ||
      length(each.value.data_sources.syslog) > 0 ||
      length(each.value.data_sources.windows_event_logs) > 0 ||
      length(each.value.data_sources.extensions) > 0
    ) ? [each.value.data_sources] : []
    content {
      dynamic "performance_counter" {
        for_each = data_sources.value.performance_counters
        content {
          name                          = performance_counter.value.name
          streams                       = performance_counter.value.streams
          sampling_frequency_in_seconds = performance_counter.value.sampling_frequency_in_seconds
          counter_specifiers            = performance_counter.value.counter_specifiers
        }
      }

      dynamic "syslog" {
        for_each = data_sources.value.syslog
        content {
          name           = syslog.value.name
          streams        = syslog.value.streams
          facility_names = syslog.value.facility_names
          log_levels     = syslog.value.log_levels
        }
      }

      dynamic "windows_event_log" {
        for_each = data_sources.value.windows_event_logs
        content {
          name           = windows_event_log.value.name
          streams        = windows_event_log.value.streams
          x_path_queries = windows_event_log.value.x_path_queries
        }
      }

      dynamic "extension" {
        for_each = data_sources.value.extensions
        content {
          name               = extension.value.name
          streams            = extension.value.streams
          extension_name     = extension.value.extension_name
          extension_json     = extension.value.extension_json
          input_data_sources = extension.value.input_data_sources
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition = each.value.identity == null || (
        contains(["SystemAssigned", "UserAssigned"], each.value.identity.type) &&
        (each.value.identity.type != "UserAssigned" || length(each.value.identity.identity_ids) > 0)
      )
      error_message = "DCR identity type must be SystemAssigned or UserAssigned; identity_ids is required for UserAssigned."
    }

    precondition {
      condition     = contains(["Linux", "Windows", "AgentDirectToStore", "WorkspaceTransforms", "Direct"], each.value.kind)
      error_message = "DCR kind must be Linux, Windows, AgentDirectToStore, WorkspaceTransforms or Direct."
    }

    precondition {
      condition     = length(each.value.destinations.log_analytics) > 0 || each.value.destinations.azure_monitor_metrics
      error_message = "DCR must configure at least one log_analytics destination or azure_monitor_metrics."
    }

    precondition {
      condition     = length(each.value.data_flows) > 0
      error_message = "DCR must define at least one data_flow."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_monitor_data_collection_rule_association" "this" {
  for_each = var.data_collection_rule_associations

  name                        = each.value.name
  target_resource_id          = each.value.target_resource_id
  data_collection_rule_id     = each.value.data_collection_rule_key != null ? azurerm_monitor_data_collection_rule.this[each.value.data_collection_rule_key].id : null
  data_collection_endpoint_id = each.value.data_collection_endpoint_id
  description                 = each.value.description

  lifecycle {
    precondition {
      condition     = (each.value.data_collection_rule_key != null) != (each.value.data_collection_endpoint_id != null)
      error_message = "Exactly one of data_collection_rule_key or data_collection_endpoint_id must be set."
    }

    precondition {
      condition     = each.value.data_collection_rule_key == null || contains(keys(var.data_collection_rules), each.value.data_collection_rule_key)
      error_message = "data_collection_rule_key does not exist."
    }
  }
}
