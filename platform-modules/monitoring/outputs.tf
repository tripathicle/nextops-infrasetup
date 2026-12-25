# ============================================================
# MONITORING MODULE — OUTPUTS
# ============================================================

output "monitoring" {
  description = "Monitoring resources (Log Analytics, Application Insights)."
  value = {
    log_analytics_workspace = {
      id   = azurerm_log_analytics_workspace.this.id
      name = azurerm_log_analytics_workspace.this.name
    }
    application_insights = {
      id                  = azurerm_application_insights.this.id
      name                = azurerm_application_insights.this.name
      connection_string   = azurerm_application_insights.this.connection_string
      instrumentation_key = azurerm_application_insights.this.instrumentation_key
    }
  }
}
output "action_groups" {
  description = "Map of action group key -> { id, name }."
  value = {
    for key, ag in azurerm_monitor_action_group.this :
    key => { id = ag.id, name = ag.name }
  }
}

output "metric_alerts" {
  description = "Map of metric alert key -> { id, name }."
  value = {
    for key, alert in azurerm_monitor_metric_alert.this :
    key => { id = alert.id, name = alert.name }
  }
}

output "diagnostic_settings" {
  description = "Map of diagnostic setting key -> { id, name }."
  value = {
    for key, ds in azurerm_monitor_diagnostic_setting.this :
    key => { id = ds.id, name = ds.name }
  }
}
