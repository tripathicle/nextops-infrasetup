# ============================================================
# MONITORING MODULE — AzureRM 5.16.0
# ============================================================
# Log Analytics Workspace + workspace-based Application Insights.
#
# AzureRM 5.x note:
#   Application Insights MUST be workspace-based (workspace_id).
#   Classic Application Insights is deprecated.
# ============================================================

resource "azurerm_log_analytics_workspace" "this" {
  name                = var.log_analytics_workspace_name
  location            = var.resource_groups[var.log_analytics_workspace_resource_group_key].location
  resource_group_name = var.resource_groups[var.log_analytics_workspace_resource_group_key].name

  sku               = var.log_analytics_sku
  retention_in_days = var.log_analytics_retention_in_days

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z0-9][a-z0-9-]{2,61}[a-z0-9]$", var.log_analytics_workspace_name))
      error_message = "Log Analytics workspace name must be 4-63 chars, lowercase alphanumeric and hyphens, cannot start/end with hyphen."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), var.log_analytics_workspace_resource_group_key)
      error_message = "log_analytics_workspace_resource_group_key '${var.log_analytics_workspace_resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_application_insights" "this" {
  name                = var.application_insights_name
  location            = var.resource_groups[var.application_insights_resource_group_key].location
  resource_group_name = var.resource_groups[var.application_insights_resource_group_key].name

  application_type  = var.application_insights_application_type
  retention_in_days = var.application_insights_retention_in_days

  # Workspace-based Application Insights (required; classic is deprecated)
  workspace_id = azurerm_log_analytics_workspace.this.id

  tags = var.common_tags

  lifecycle {
    precondition {
      condition = contains(
        [30, 60, 90, 120, 180, 270, 365, 550, 730],
        var.application_insights_retention_in_days
      )
      error_message = "Application Insights retention_in_days must be one of: 30, 60, 90, 120, 180, 270, 365, 550, 730."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), var.application_insights_resource_group_key)
      error_message = "application_insights_resource_group_key '${var.application_insights_resource_group_key}' does not exist."
    }
  }
}
resource "azurerm_monitor_action_group" "this" {
  for_each = var.action_groups

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  short_name          = each.value.short_name
  enabled             = each.value.enabled

  dynamic "email_receiver" {
    for_each = each.value.email_receivers
    content {
      name                    = email_receiver.value.name
      email_address           = email_receiver.value.email_address
      use_common_alert_schema = email_receiver.value.use_common_alert_schema
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = length(each.value.short_name) <= 12
      error_message = "action group short_name must be 12 characters or fewer."
    }
  }
}

resource "azurerm_monitor_metric_alert" "this" {
  for_each = var.metric_alerts

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  scopes              = each.value.scopes
  description         = each.value.description
  enabled             = each.value.enabled
  severity            = each.value.severity
  frequency           = each.value.frequency
  window_size         = each.value.window_size
  auto_mitigate       = each.value.auto_mitigate

  criteria {
    metric_namespace = each.value.criteria.metric_namespace
    metric_name      = each.value.criteria.metric_name
    aggregation      = each.value.criteria.aggregation
    operator         = each.value.criteria.operator
    threshold        = each.value.criteria.threshold
  }

  dynamic "action" {
    for_each = each.value.action_group_keys
    content {
      action_group_id = azurerm_monitor_action_group.this[action.value].id
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = alltrue([for key in each.value.action_group_keys : contains(keys(var.action_groups), key)])
      error_message = "Every metric alert action_group_key must exist in action_groups."
    }
    precondition {
      condition     = alltrue([for scope in each.value.scopes : can(regex("^/subscriptions/", scope))])
      error_message = "Every metric alert scope must be an Azure resource ID starting with /subscriptions/."
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.diagnostic_settings

  name                           = each.value.name
  target_resource_id             = each.value.target_resource_id
  log_analytics_workspace_id     = azurerm_log_analytics_workspace.this.id
  log_analytics_destination_type = each.value.log_analytics_destination_type

  dynamic "enabled_log" {
    for_each = each.value.logs
    content {
      category       = enabled_log.value.category
      category_group = enabled_log.value.category_group
    }
  }

  dynamic "enabled_metric" {
    for_each = each.value.metrics
    content {
      category = enabled_metric.value.category
    }
  }

  lifecycle {
    precondition {
      condition     = can(regex("^/subscriptions/", each.value.target_resource_id))
      error_message = "target_resource_id must be an Azure resource ID starting with /subscriptions/."
    }
    precondition {
      condition     = contains(["Dedicated", "AzureDiagnostics"], each.value.log_analytics_destination_type)
      error_message = "log_analytics_destination_type must be 'Dedicated' or 'AzureDiagnostics'."
    }
    precondition {
      condition     = length(each.value.logs) > 0 || length(each.value.metrics) > 0
      error_message = "At least one log or metric must be enabled."
    }
  }
}
