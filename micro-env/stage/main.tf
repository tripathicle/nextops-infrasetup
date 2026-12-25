# ============================================================
# PARENT MAIN - Microservices environment
# ============================================================
# Owns its own state (see provider.tf backend key). Consumes shared
# modules from ../../modules and ../../platform-modules plus reusable
# microservice modules from ../../micro-modules. No VM/IaaS resources here.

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

module "public_ip" {
  source = "../../modules/public-ip"
  count  = length(var.public_ips) > 0 ? 1 : 0

  public_ips      = var.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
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
  metric_alerts                              = local.metric_alerts
  diagnostic_settings                        = local.diagnostic_settings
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
  kubernetes_backups                         = local.kubernetes_backups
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
  mssql_failover_groups               = {}
  resource_groups                     = module.resource_group.resource_groups
  common_tags                         = local.common_tags
}

# ---------------- Foundation and microservice modules ----------------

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

module "aks" {
  source = "../../micro-modules/aks"

  kubernetes_clusters = local.kubernetes_clusters
  node_pools          = local.node_pools
  log_analytics_workspaces = {
    central = module.monitoring.monitoring.log_analytics_workspace
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

module "acr" {
  source = "../../micro-modules/acr"

  container_registries = local.container_registries
  resource_groups      = module.resource_group.resource_groups
  common_tags          = local.common_tags
}

module "workload_identity" {
  source = "../../micro-modules/workload-identity"

  managed_identities             = var.managed_identities
  federated_identity_credentials = local.federated_identity_credentials
  resource_groups                = module.resource_group.resource_groups
  common_tags                    = local.common_tags
}

module "ingress" {
  source = "../../micro-modules/ingress"

  application_gateways = local.application_gateways
  resource_groups      = module.resource_group.resource_groups
  common_tags          = local.common_tags
}

module "private_endpoint" {
  source = "../../paas-modules/private-endpoint"

  private_endpoints = local.private_endpoints
  resource_groups   = module.resource_group.resource_groups
  common_tags       = local.common_tags
}

resource "azurerm_role_assignment" "this" {
  for_each = local.role_assignments

  scope                            = each.value.scope
  role_definition_name             = each.value.role_definition_name
  principal_id                     = each.value.principal_id
  skip_service_principal_aad_check = each.value.skip_service_principal_aad_check
}
