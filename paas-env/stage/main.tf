# ============================================================
# PARENT MAIN - PaaS environment
# ============================================================
# Owns its own state (see provider.tf backend key). Consumes shared
# modules from ../../modules and ../../platform-modules plus reusable
# PaaS modules from ../../paas-modules. No VM/IaaS resources here.

module "resource_group" {
  source = "../../modules/resource-group"

  resource_groups = var.resource_groups
  common_tags     = local.common_tags
  prevent_destroy = var.prevent_destroy
}

module "vnet" {
  source = "../../modules/vnet"

  vnets           = var.vnets
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

module "subnet" {
  source = "../../modules/subnet"

  subnets         = var.subnets
  vnets           = module.vnet.vnets
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

module "nsg" {
  source = "../../modules/nsg"

  network_security_groups = var.network_security_groups
  resource_groups         = module.resource_group.resource_groups
  common_tags             = local.common_tags
}

module "nsg_association" {
  source = "../../modules/nsg-association"

  nsg_associations        = var.nsg_associations
  subnets                 = module.subnet.subnets
  network_security_groups = module.nsg.network_security_groups
}

# ---------------- Shared platform modules ----------------

module "monitoring" {
  source = "../../platform-modules/monitoring"

  log_analytics_workspace_name               = var.monitoring_name
  log_analytics_workspace_resource_group_key = var.monitoring_resource_group_key
  log_analytics_sku                          = var.log_analytics_sku
  log_analytics_retention_in_days            = var.log_analytics_retention_in_days
  application_insights_name                  = var.application_insights_name
  application_insights_resource_group_key    = var.application_insights_resource_group_key
  application_insights_application_type      = var.application_insights_application_type
  application_insights_retention_in_days     = var.application_insights_retention_in_days
  action_groups                              = var.action_groups
  metric_alerts                              = var.metric_alerts
  diagnostic_settings                        = var.diagnostic_settings
  resource_groups                            = module.resource_group.resource_groups
  common_tags                                = local.common_tags
}

module "backup" {
  source = "../../platform-modules/backup"

  recovery_services_vault_name               = var.backup_vault_name
  recovery_services_vault_resource_group_key = var.backup_vault_resource_group_key
  backup_policy_name                         = var.backup_policy_name
  backup_policy_type                         = var.backup_policy_type
  backup_timezone                            = var.backup_timezone
  backup_frequency                           = var.backup_frequency
  backup_time                                = var.backup_time
  backup_weekdays                            = var.backup_weekdays
  backup_week_of_month                       = var.backup_week_of_month
  backup_month                               = var.backup_month
  retention_daily_count                      = var.retention_daily_count
  retention_weekly_count                     = var.retention_weekly_count
  retention_monthly_count                    = var.retention_monthly_count
  retention_yearly_count                     = var.retention_yearly_count
  data_protection_vaults                     = var.data_protection_vaults
  kubernetes_backups                         = var.kubernetes_backups
  resource_groups                            = module.resource_group.resource_groups
  common_tags                                = local.common_tags
}

module "governance" {
  source = "../../platform-modules/governance"

  policy_definitions     = var.governance_policy_definitions
  policy_assignments     = var.governance_policy_assignments
  policy_set_definitions = var.governance_policy_set_definitions
  resource_group_budgets = var.resource_group_budgets
  resource_groups        = module.resource_group.resource_groups
}

module "compliance" {
  source = "../../platform-modules/compliance"

  policy_definitions     = var.compliance_policy_definitions
  policy_set_definitions = var.compliance_policy_set_definitions
  policy_assignments     = var.compliance_policy_assignments
  resource_groups        = module.resource_group.resource_groups
}

module "disaster_recovery" {
  source = "../../platform-modules/disaster-recovery"

  site_recovery_fabrics               = var.site_recovery_fabrics
  site_recovery_replication_policies  = var.site_recovery_replication_policies
  site_recovery_protection_containers = var.site_recovery_protection_containers
  site_recovery_container_mappings    = var.site_recovery_container_mappings
  mssql_failover_groups               = local.mssql_failover_groups
  resource_groups                     = module.resource_group.resource_groups
  common_tags                         = local.common_tags
}

# ---------------- PaaS modules ----------------

module "key_vault" {
  source = "../../modules/key-vault"

  key_vaults      = var.key_vaults
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

module "private_dns" {
  source = "../../paas-modules/private-dns"

  private_dns_zones           = var.private_dns_zones
  private_dns_zone_vnet_links = local.private_dns_zone_vnet_links
  resource_groups             = module.resource_group.resource_groups
  common_tags                 = local.common_tags
}

module "app_service" {
  source = "../../paas-modules/app-service"

  service_plans    = var.service_plans
  linux_web_apps   = local.linux_web_apps
  windows_web_apps = local.windows_web_apps
  resource_groups  = module.resource_group.resource_groups
  common_tags      = local.common_tags
}

module "function_app" {
  source = "../../paas-modules/function-app"

  function_plans        = var.function_plans
  linux_function_apps   = local.linux_function_apps
  windows_function_apps = local.windows_function_apps
  resource_groups       = module.resource_group.resource_groups
  common_tags           = local.common_tags
}

module "container_app" {
  source = "../../paas-modules/container-app"

  container_app_environments = local.container_app_environments
  container_apps             = var.container_apps
  resource_groups            = module.resource_group.resource_groups
  common_tags                = local.common_tags
}

module "api_management" {
  source = "../../paas-modules/api-management"

  api_management_services = var.api_management_services
  resource_groups         = module.resource_group.resource_groups
  common_tags             = local.common_tags
}

module "azure_sql" {
  source = "../../paas-modules/azure-sql"

  mssql_servers       = var.mssql_servers
  mssql_databases     = var.mssql_databases
  mssql_elastic_pools = var.mssql_elastic_pools
  resource_groups     = module.resource_group.resource_groups
  common_tags         = local.common_tags
}

module "postgresql" {
  source = "../../paas-modules/postgresql-flexible"

  postgresql_flexible_servers = local.postgresql_flexible_servers
  postgresql_databases        = var.postgresql_databases
  postgresql_configurations   = var.postgresql_configurations
  resource_groups             = module.resource_group.resource_groups
  common_tags                 = local.common_tags
}

module "mysql" {
  source = "../../paas-modules/mysql-flexible"

  mysql_flexible_servers = local.mysql_flexible_servers
  mysql_databases        = var.mysql_databases
  resource_groups        = module.resource_group.resource_groups
  common_tags            = local.common_tags
}

module "cosmos_db" {
  source = "../../paas-modules/cosmos-db"

  cosmosdb_accounts       = var.cosmosdb_accounts
  cosmosdb_sql_databases  = var.cosmosdb_sql_databases
  cosmosdb_sql_containers = var.cosmosdb_sql_containers
  resource_groups         = module.resource_group.resource_groups
  common_tags             = local.common_tags
}

module "redis" {
  source = "../../paas-modules/redis"

  managed_redis_instances = var.managed_redis_instances
  resource_groups         = module.resource_group.resource_groups
  common_tags             = local.common_tags
}

module "service_bus" {
  source = "../../paas-modules/service-bus"

  servicebus_namespaces                = var.servicebus_namespaces
  servicebus_queues                    = var.servicebus_queues
  servicebus_topics                    = var.servicebus_topics
  servicebus_subscriptions             = var.servicebus_subscriptions
  servicebus_disaster_recovery_configs = var.servicebus_disaster_recovery_configs
  resource_groups                      = module.resource_group.resource_groups
  common_tags                          = local.common_tags
}

module "event_grid" {
  source = "../../paas-modules/event-grid"

  eventgrid_topics              = var.eventgrid_topics
  eventgrid_event_subscriptions = var.eventgrid_event_subscriptions
  resource_groups               = module.resource_group.resource_groups
  common_tags                   = local.common_tags
}

module "event_hubs" {
  source = "../../paas-modules/event-hubs"

  eventhub_namespaces      = var.eventhub_namespaces
  eventhubs                = var.eventhubs
  eventhub_consumer_groups = var.eventhub_consumer_groups
  resource_groups          = module.resource_group.resource_groups
  common_tags              = local.common_tags
}

module "storage_account" {
  source = "../../paas-modules/storage-account"

  storage_accounts            = var.storage_accounts
  storage_containers          = var.storage_containers
  storage_file_shares         = var.storage_file_shares
  storage_management_policies = var.storage_management_policies
  resource_groups             = module.resource_group.resource_groups
  common_tags                 = local.common_tags
}

module "app_configuration" {
  source = "../../paas-modules/app-configuration"

  app_configuration_stores = var.app_configuration_stores
  app_configuration_keys   = var.app_configuration_keys
  resource_groups          = module.resource_group.resource_groups
  common_tags              = local.common_tags
}

module "private_endpoint" {
  source = "../../paas-modules/private-endpoint"

  private_endpoints = local.private_endpoints
  resource_groups   = module.resource_group.resource_groups
  common_tags       = local.common_tags
}
