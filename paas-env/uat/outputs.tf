output "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  value       = module.resource_group.resource_groups
}

output "monitoring" {
  description = "Shared monitoring outputs."
  value       = module.monitoring.monitoring
  sensitive   = true
}

output "backup" {
  description = "Shared backup outputs."
  value       = module.backup.backup
}

output "private_endpoints" {
  description = "Map of private endpoint key -> { id, name, private_ip_address }."
  value       = module.private_endpoint.private_endpoints
}

output "service_endpoints" {
  description = "Map of service key -> endpoints/IDs for consumption by application teams."
  value = {
    app_service_plans     = module.app_service.service_plans
    linux_web_apps        = module.app_service.linux_web_apps
    windows_web_apps      = module.app_service.windows_web_apps
    linux_function_apps   = module.function_app.linux_function_apps
    windows_function_apps = module.function_app.windows_function_apps
    container_apps        = module.container_app.container_apps
    api_management        = module.api_management.api_management_services
    mssql_servers         = module.azure_sql.mssql_servers
    postgresql_servers    = module.postgresql.postgresql_flexible_servers
    mysql_servers         = module.mysql.mysql_flexible_servers
    cosmosdb_accounts     = module.cosmos_db.cosmosdb_accounts
    redis                 = module.redis.managed_redis_instances
    servicebus_namespaces = module.service_bus.servicebus_namespaces
    eventgrid_topics      = module.event_grid.eventgrid_topics
    eventhub_namespaces   = module.event_hubs.eventhub_namespaces
    storage_accounts      = module.storage_account.storage_accounts
    app_configuration     = module.app_configuration.app_configuration_stores
  }
}

output "compliance" {
  description = "Compliance policy/initiative/assignment outputs."
  value = {
    policy_definitions     = module.compliance.policy_definitions
    policy_set_definitions = module.compliance.policy_set_definitions
    policy_assignments     = module.compliance.policy_assignments
  }
}

output "disaster_recovery" {
  description = "DR strategy and configured resources."
  value       = module.disaster_recovery.strategy_summary
}
