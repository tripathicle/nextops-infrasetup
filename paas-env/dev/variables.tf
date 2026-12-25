variable "subscription_id" {
  description = "Azure subscription ID. Leave null to use ARM_SUBSCRIPTION_ID / Azure CLI context."
  type        = string
  default     = null
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}

variable "prevent_destroy" {
  description = "Prevent destruction of resource groups managed by this root."
  type        = bool
  default     = true
}

variable "resource_groups" {
  description = "Map of resource group key -> { name, location }."
  type = map(object({
    name     = string
    location = string
  }))
}

variable "vnets" {
  description = "Map of VNet key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    address_space      = list(string)
  }))
}

variable "subnets" {
  description = "Map of subnet key -> configuration."
  type = map(object({
    name                              = string
    vnet_key                          = string
    resource_group_key                = string
    address_prefixes                  = list(string)
    private_endpoint_network_policies = optional(string, "Disabled")
    default_outbound_access_enabled   = optional(bool, false)
    service_endpoints                 = optional(list(string), [])
    delegations = optional(list(object({
      name         = string
      service_name = string
      actions      = list(string)
    })), [])
  }))
}

variable "network_security_groups" {
  description = "Map of NSG key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    security_rules = map(object({
      name                         = string
      priority                     = number
      direction                    = string
      access                       = string
      protocol                     = string
      source_port_range            = optional(string, "*")
      destination_port_range       = optional(string, "*")
      source_address_prefix        = optional(string, null)
      destination_address_prefix   = optional(string, null)
      source_address_prefixes      = optional(list(string), null)
      destination_address_prefixes = optional(list(string), null)
      description                  = string
    }))
  }))
}

variable "nsg_associations" {
  description = "Map of NSG association key -> { subnet_key, nsg_key }."
  type = map(object({
    subnet_key = string
    nsg_key    = string
  }))
  default = {}
}

variable "monitoring_name" {
  description = "Log Analytics workspace name."
  type        = string
}

variable "monitoring_resource_group_key" {
  description = "Resource group key for Log Analytics."
  type        = string
}

variable "log_analytics_sku" {
  description = "Log Analytics SKU."
  type        = string
  default     = "PerGB2018"
}

variable "log_analytics_retention_in_days" {
  description = "Log Analytics retention in days."
  type        = number
  default     = 30
}

variable "application_insights_name" {
  description = "Application Insights name."
  type        = string
}

variable "application_insights_resource_group_key" {
  description = "Resource group key for Application Insights."
  type        = string
}

variable "application_insights_application_type" {
  description = "Application Insights application type."
  type        = string
  default     = "web"
}

variable "application_insights_retention_in_days" {
  description = "Application Insights retention in days."
  type        = number
  default     = 90
}

variable "action_groups" {
  description = "Map of action group key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    short_name         = string
    enabled            = optional(bool, true)
    email_receivers = optional(list(object({
      name                    = string
      email_address           = string
      use_common_alert_schema = optional(bool, true)
    })), [])
  }))
  default = {}
}

variable "metric_alerts" {
  description = "Map of metric alert key -> configuration (scopes are Azure resource IDs)."
  type = map(object({
    name               = string
    resource_group_key = string
    scopes             = list(string)
    description        = optional(string, null)
    enabled            = optional(bool, true)
    severity           = optional(number, 2)
    frequency          = optional(string, "PT5M")
    window_size        = optional(string, "PT5M")
    auto_mitigate      = optional(bool, true)
    action_group_keys  = optional(list(string), [])
    criteria = object({
      aggregation      = string
      metric_name      = string
      metric_namespace = string
      operator         = string
      threshold        = number
    })
  }))
  default = {}
}

variable "diagnostic_settings" {
  description = "Map of diagnostic setting key -> configuration."
  type = map(object({
    name                           = string
    target_resource_id             = string
    log_analytics_destination_type = optional(string, "Dedicated")
    logs = list(object({
      category       = optional(string, null)
      category_group = optional(string, null)
    }))
    metrics = optional(list(object({ category = string })), [])
  }))
  default = {}
}

variable "backup_vault_name" {
  description = "Recovery Services Vault name."
  type        = string
}

variable "backup_vault_resource_group_key" {
  description = "Resource group key for the Recovery Services Vault."
  type        = string
}

variable "backup_policy_name" {
  description = "VM backup policy name."
  type        = string
  default     = "daily-24h-retention"
}

variable "backup_policy_type" {
  description = "Backup policy type: V1 or V2."
  type        = string
  default     = "V1"
}

variable "backup_timezone" {
  description = "Backup timezone."
  type        = string
  default     = "Central European Standard Time"
}

variable "backup_frequency" {
  description = "Backup frequency: Daily or Weekly."
  type        = string
  default     = "Daily"
}

variable "backup_time" {
  description = "Backup time (HH:MM)."
  type        = string
  default     = "01:00"
}

variable "backup_weekdays" {
  description = "Weekdays for retention."
  type        = list(string)
  default     = ["Sunday"]
}

variable "backup_week_of_month" {
  description = "Week of month for monthly retention."
  type        = string
  default     = "First"
}

variable "backup_month" {
  description = "Month for yearly retention."
  type        = string
  default     = "January"
}

variable "retention_daily_count" {
  description = "Daily retention count."
  type        = number
  default     = 30
}

variable "retention_weekly_count" {
  description = "Weekly retention count."
  type        = number
  default     = 4
}

variable "retention_monthly_count" {
  description = "Monthly retention count."
  type        = number
  default     = 0
}

variable "retention_yearly_count" {
  description = "Yearly retention count."
  type        = number
  default     = 0
}

variable "data_protection_vaults" {
  description = "Map of Backup Vault key -> configuration."
  type = map(object({
    name                         = string
    resource_group_key           = string
    datastore_type               = string
    redundancy                   = string
    soft_delete                  = optional(string, "On")
    cross_region_restore_enabled = optional(bool, false)
    identity_type                = optional(string, null)
    identity_ids                 = optional(list(string), [])
  }))
  default = {}
}

variable "kubernetes_backups" {
  description = "Map of AKS backup key -> configuration (microservices roots)."
  type = map(object({
    name                              = string
    resource_group_key                = string
    vault_key                         = string
    kubernetes_cluster_id             = string
    snapshot_resource_group_name      = string
    location                          = string
    backup_repeating_time_intervals   = list(string)
    default_retention_duration        = string
    default_retention_data_store_type = optional(string, "OperationalStore")
  }))
  default = {}
}

variable "governance_policy_definitions" {
  description = "Map of governance policy definition key -> configuration."
  type = map(object({
    name                = string
    display_name        = string
    policy_type         = optional(string, "Custom")
    mode                = optional(string, "All")
    description         = optional(string, null)
    management_group_id = optional(string, null)
    policy_rule         = string
    metadata            = optional(string, null)
    parameters          = optional(string, null)
  }))
  default = {}
}

variable "governance_policy_assignments" {
  description = "Map of governance policy assignment key -> configuration."
  type = map(object({
    name                  = string
    resource_group_key    = string
    policy_definition_key = optional(string, null)
    policy_definition_id  = optional(string, null)
    display_name          = optional(string, null)
    description           = optional(string, null)
    enforce               = optional(bool, true)
    location              = optional(string, null)
    metadata              = optional(string, null)
    parameters            = optional(string, null)
    not_scopes            = optional(list(string), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "governance_policy_set_definitions" {
  description = "Map of governance policy initiative key -> configuration."
  type = map(object({
    name                = string
    display_name        = string
    policy_type         = optional(string, "Custom")
    description         = optional(string, null)
    management_group_id = optional(string, null)
    metadata            = optional(string, null)
    parameters          = optional(string, null)
    policy_definition_groups = optional(list(object({
      name         = string
      display_name = string
      category     = optional(string, null)
      description  = optional(string, null)
    })), [])
    policy_definition_references = list(object({
      reference_id          = string
      policy_definition_key = optional(string, null)
      policy_definition_id  = optional(string, null)
      parameter_values      = optional(string, null)
      policy_group_names    = optional(list(string), [])
    }))
  }))
  default = {}
}

variable "resource_group_budgets" {
  description = "Map of budget key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    amount             = number
    time_grain         = optional(string, "Monthly")
    start_date         = string
    end_date           = optional(string, null)
    notifications = list(object({
      enabled        = optional(bool, true)
      threshold      = number
      operator       = string
      threshold_type = optional(string, "Actual")
      contact_emails = optional(list(string), [])
      contact_groups = optional(list(string), [])
      contact_roles  = optional(list(string), [])
    }))
    filters = optional(object({
      dimensions = optional(list(object({
        name     = string
        operator = optional(string, "In")
        values   = list(string)
      })), [])
      tags = optional(list(object({
        name     = string
        operator = optional(string, "In")
        values   = list(string)
      })), [])
    }), null)
  }))
  default = {}
}

variable "compliance_policy_definitions" {
  description = "Map of compliance policy definition key -> configuration (audit-oriented)."
  type = map(object({
    name                = string
    display_name        = string
    policy_type         = optional(string, "Custom")
    mode                = optional(string, "All")
    description         = optional(string, null)
    management_group_id = optional(string, null)
    policy_rule         = string
    metadata            = optional(string, null)
    parameters          = optional(string, null)
  }))
  default = {}
}

variable "compliance_policy_set_definitions" {
  description = "Map of compliance initiative key -> configuration."
  type = map(object({
    name                = string
    display_name        = string
    policy_type         = optional(string, "Custom")
    description         = optional(string, null)
    management_group_id = optional(string, null)
    metadata            = optional(string, null)
    parameters          = optional(string, null)
    policy_definition_references = list(object({
      reference_id          = string
      policy_definition_key = optional(string, null)
      policy_definition_id  = optional(string, null)
      parameter_values      = optional(string, null)
      policy_group_names    = optional(list(string), [])
    }))
  }))
  default = {}
}

variable "compliance_policy_assignments" {
  description = "Map of compliance policy assignment key -> configuration. enforce defaults false (audit-first)."
  type = map(object({
    name                  = string
    resource_group_key    = string
    policy_definition_key = optional(string, null)
    policy_set_key        = optional(string, null)
    policy_definition_id  = optional(string, null)
    display_name          = optional(string, null)
    description           = optional(string, null)
    enforce               = optional(bool, false)
    location              = optional(string, null)
    metadata              = optional(string, null)
    parameters            = optional(string, null)
    not_scopes            = optional(list(string), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "site_recovery_fabrics" {
  description = "Map of ASR fabric key -> configuration."
  type = map(object({
    name                = string
    resource_group_key  = string
    recovery_vault_name = string
    location            = string
  }))
  default = {}
}

variable "site_recovery_replication_policies" {
  description = "Map of ASR replication policy key -> configuration."
  type = map(object({
    name                                                 = string
    resource_group_key                                   = string
    recovery_vault_name                                  = string
    recovery_point_retention_in_minutes                  = number
    application_consistent_snapshot_frequency_in_minutes = number
  }))
  default = {}
}

variable "site_recovery_protection_containers" {
  description = "Map of ASR protection container key -> configuration."
  type = map(object({
    name                = string
    resource_group_key  = string
    recovery_vault_name = string
    fabric_key          = string
  }))
  default = {}
}

variable "site_recovery_container_mappings" {
  description = "Map of ASR container mapping key -> configuration."
  type = map(object({
    name                   = string
    resource_group_key     = string
    recovery_vault_name    = string
    source_fabric_key      = string
    source_container_key   = string
    target_container_key   = string
    replication_policy_key = string
  }))
  default = {}
}

variable "mssql_failover_group_requests" {
  description = "Map of SQL failover group key -> logical server keys within this root."
  type = map(object({
    name                 = string
    server_key           = string
    partner_server_key   = string
    failover_policy_mode = optional(string, "Automatic")
    grace_minutes        = optional(number, 60)
  }))
  default = {}
}

variable "private_dns_zones" {
  description = "Map of Private DNS zone key -> { name, resource_group_key }."
  type = map(object({
    name               = string
    resource_group_key = string
  }))
  default = {}
}

variable "private_endpoint_requests" {
  description = "Map of Private Endpoint key -> request referencing logical subnet_key and PaaS target_type/target_key."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    target_type        = string
    target_key         = string
    subresource_names  = list(string)
    dns_zone_names     = optional(list(string), [])
  }))
  default = {}
}

variable "key_vaults" {
  description = "Map of Key Vault key -> configuration."
  type = map(object({
    name                            = string
    resource_group_key              = string
    sku_name                        = optional(string, "standard")
    soft_delete_retention_days      = optional(number, 90)
    purge_protection_enabled        = optional(bool, true)
    public_network_access_enabled   = optional(bool, false)
    enabled_for_disk_encryption     = optional(bool, false)
    enabled_for_deployment          = optional(bool, true)
    enabled_for_template_deployment = optional(bool, true)
    rbac_authorization_enabled      = optional(bool, true)
  }))
  default = {}
}

variable "service_plans" {
  description = "Map of App Service Plan key -> configuration."
  type = map(object({
    name                     = string
    resource_group_key       = string
    os_type                  = string
    sku_name                 = string
    per_site_scaling_enabled = optional(bool, false)
    zone_balancing_enabled   = optional(bool, false)
    worker_count             = optional(number, null)
    tags                     = optional(map(string), {})
  }))
  default = {}
}

variable "linux_web_apps" {
  description = "Map of Linux Web App key -> configuration (virtual_network_subnet_key resolved in root)."
  type = map(object({
    name                          = string
    resource_group_key            = string
    service_plan_key              = string
    https_only                    = optional(bool, true)
    public_network_access_enabled = optional(bool, false)
    virtual_network_subnet_key    = optional(string, null)
    app_settings                  = optional(map(string), {})
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    site_config = optional(object({
      always_on              = optional(bool, true)
      minimum_tls_version    = optional(string, "1.2")
      ftps_state             = optional(string, "Disabled")
      http2_enabled          = optional(bool, false)
      health_check_path      = optional(string, null)
      worker_count           = optional(number, null)
      vnet_route_all_enabled = optional(bool, false)
      application_stack = optional(object({
        dotnet_version           = optional(string, null)
        node_version             = optional(string, null)
        python_version           = optional(string, null)
        php_version              = optional(string, null)
        java_version             = optional(string, null)
        java_server              = optional(string, null)
        java_server_version      = optional(string, null)
        docker_image_name        = optional(string, null)
        docker_registry_url      = optional(string, null)
        docker_registry_username = optional(string, null)
        docker_registry_password = optional(string, null)
      }), null)
    }), {})
  }))
  default = {}
}

variable "windows_web_apps" {
  description = "Map of Windows Web App key -> configuration (virtual_network_subnet_key resolved in root)."
  type = map(object({
    name                          = string
    resource_group_key            = string
    service_plan_key              = string
    https_only                    = optional(bool, true)
    public_network_access_enabled = optional(bool, false)
    virtual_network_subnet_key    = optional(string, null)
    app_settings                  = optional(map(string), {})
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    site_config = optional(object({
      always_on              = optional(bool, true)
      minimum_tls_version    = optional(string, "1.2")
      ftps_state             = optional(string, "Disabled")
      http2_enabled          = optional(bool, false)
      health_check_path      = optional(string, null)
      worker_count           = optional(number, null)
      vnet_route_all_enabled = optional(bool, false)
      application_stack = optional(object({
        current_stack       = optional(string, null)
        dotnet_version      = optional(string, null)
        dotnet_core_version = optional(string, null)
        node_version        = optional(string, null)
        java_version        = optional(string, null)
        python              = optional(bool, null)
      }), null)
    }), {})
  }))
  default = {}
}

variable "function_plans" {
  description = "Map of Function App Service Plan key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    os_type            = string
    sku_name           = string
    worker_count       = optional(number, null)
    tags               = optional(map(string), {})
  }))
  default = {}
}

variable "linux_function_apps" {
  description = "Map of Linux Function App key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    service_plan_key              = string
    storage_account_name          = optional(string, null)
    storage_account_access_key    = optional(string, null)
    storage_uses_managed_identity = optional(bool, true)
    https_only                    = optional(bool, true)
    public_network_access_enabled = optional(bool, false)
    virtual_network_subnet_key    = optional(string, null)
    app_settings                  = optional(map(string), {})
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    site_config = optional(object({
      always_on                        = optional(bool, true)
      minimum_tls_version              = optional(string, "1.2")
      ftps_state                       = optional(string, "Disabled")
      http2_enabled                    = optional(bool, false)
      health_check_path                = optional(string, null)
      app_scale_limit                  = optional(number, null)
      elastic_instance_minimum         = optional(number, null)
      runtime_scale_monitoring_enabled = optional(bool, false)
      application_stack = optional(object({
        dotnet_version              = optional(string, null)
        node_version                = optional(string, null)
        python_version              = optional(string, null)
        java_version                = optional(string, null)
        powershell_core_version     = optional(string, null)
        use_custom_runtime          = optional(bool, null)
        use_dotnet_isolated_runtime = optional(bool, null)
      }), null)
    }), {})
  }))
  default = {}
}

variable "windows_function_apps" {
  description = "Map of Windows Function App key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    service_plan_key              = string
    storage_account_name          = optional(string, null)
    storage_account_access_key    = optional(string, null)
    storage_uses_managed_identity = optional(bool, true)
    https_only                    = optional(bool, true)
    public_network_access_enabled = optional(bool, false)
    virtual_network_subnet_key    = optional(string, null)
    app_settings                  = optional(map(string), {})
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    site_config = optional(object({
      always_on                        = optional(bool, true)
      minimum_tls_version              = optional(string, "1.2")
      ftps_state                       = optional(string, "Disabled")
      http2_enabled                    = optional(bool, false)
      health_check_path                = optional(string, null)
      app_scale_limit                  = optional(number, null)
      elastic_instance_minimum         = optional(number, null)
      runtime_scale_monitoring_enabled = optional(bool, false)
      application_stack = optional(object({
        dotnet_version          = optional(string, null)
        node_version            = optional(string, null)
        java_version            = optional(string, null)
        powershell_core_version = optional(string, null)
        use_custom_runtime      = optional(bool, null)
      }), null)
    }), {})
  }))
  default = {}
}

variable "container_app_environments" {
  description = "Map of Container App Environment key -> configuration (infrastructure_subnet_key resolved in root)."
  type = map(object({
    name                           = string
    resource_group_key             = string
    use_central_log_analytics      = optional(bool, true)
    infrastructure_subnet_key      = optional(string, null)
    internal_load_balancer_enabled = optional(bool, false)
    zone_redundancy_enabled        = optional(bool, false)
    public_network_access          = optional(string, "Disabled")
    workload_profiles = optional(list(object({
      name                  = string
      workload_profile_type = string
      minimum_count         = optional(number, null)
      maximum_count         = optional(number, null)
    })), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "container_apps" {
  description = "Map of Container App key -> configuration."
  type = map(object({
    name                  = string
    resource_group_key    = string
    environment_key       = string
    revision_mode         = optional(string, "Single")
    workload_profile_name = optional(string, null)
    min_replicas          = optional(number, 0)
    max_replicas          = optional(number, 1)
    containers = list(object({
      name    = string
      image   = string
      cpu     = number
      memory  = string
      command = optional(list(string), [])
      args    = optional(list(string), [])
      env = optional(list(object({
        name        = string
        value       = optional(string, null)
        secret_name = optional(string, null)
      })), [])
    }))
    ingress = optional(object({
      external_enabled           = optional(bool, false)
      target_port                = number
      transport                  = optional(string, "auto")
      allow_insecure_connections = optional(bool, false)
      traffic_weight = optional(list(object({
        percentage      = number
        latest_revision = optional(bool, true)
        label           = optional(string, null)
        revision_suffix = optional(string, null)
      })), [])
    }), null)
    secrets = optional(list(object({
      name                = string
      value               = optional(string, null)
      key_vault_secret_id = optional(string, null)
      identity            = optional(string, null)
    })), [])
    registries = optional(list(object({
      server               = string
      username             = optional(string, null)
      password_secret_name = optional(string, null)
      identity             = optional(string, null)
    })), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "api_management_services" {
  description = "Map of API Management service key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    publisher_name                = string
    publisher_email               = string
    sku_name                      = string
    min_api_version               = optional(string, null)
    public_network_access_enabled = optional(bool, false)
    virtual_network_type          = optional(string, "None")
    zones                         = optional(list(string), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "mssql_servers" {
  description = "Map of Azure SQL logical server key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    version                       = string
    administrator_login           = optional(string, null)
    administrator_password        = optional(string, null)
    minimum_tls_version           = optional(string, "1.2")
    public_network_access_enabled = optional(bool, false)
    connection_policy             = optional(string, "Default")
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    azuread_administrator = optional(object({
      login_username              = string
      object_id                   = string
      tenant_id                   = optional(string, null)
      azuread_authentication_only = optional(bool, false)
    }), null)
  }))
  default = {}
}

variable "mssql_databases" {
  description = "Map of Azure SQL database key -> configuration."
  type = map(object({
    name                        = string
    server_key                  = string
    sku_name                    = optional(string, "Basic")
    max_size_gb                 = optional(number, 2)
    min_capacity                = optional(number, null)
    auto_pause_delay_in_minutes = optional(number, null)
    zone_redundant              = optional(bool, false)
    geo_backup_enabled          = optional(bool, true)
    storage_account_type        = optional(string, "Local")
    read_scale                  = optional(bool, false)
    elastic_pool_key            = optional(string, null)
    short_term_retention_policy = optional(object({
      retention_days           = number
      backup_interval_in_hours = optional(number, 12)
    }), null)
    long_term_retention_policy = optional(object({
      weekly_retention  = optional(string, null)
      monthly_retention = optional(string, null)
      yearly_retention  = optional(string, null)
      week_of_year      = optional(number, null)
    }), null)
  }))
  default = {}
}

variable "mssql_elastic_pools" {
  description = "Map of Azure SQL elastic pool key -> configuration."
  type = map(object({
    name           = string
    server_key     = string
    sku_name       = string
    tier           = string
    capacity       = number
    min_capacity   = number
    max_capacity   = number
    max_size_gb    = optional(number, 50)
    zone_redundant = optional(bool, false)
  }))
  default = {}
}

variable "postgresql_flexible_servers" {
  description = "Map of PostgreSQL Flexible Server key -> configuration (subnet/DNS keys resolved in root)."
  type = map(object({
    name                         = string
    resource_group_key           = string
    version                      = string
    administrator_login          = string
    administrator_password       = string
    sku_name                     = string
    storage_mb                   = optional(number, 32768)
    backup_retention_days        = optional(number, 7)
    geo_redundant_backup_enabled = optional(bool, false)
    delegated_subnet_key         = optional(string, null)
    private_dns_zone_key         = optional(string, null)
    zone                         = optional(string, null)
    high_availability = optional(object({
      mode                      = string
      standby_availability_zone = optional(string, null)
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    customer_managed_key = optional(object({
      key_vault_key_id                     = string
      primary_user_assigned_identity_id    = string
      geo_backup_key_vault_key_id          = optional(string, null)
      geo_backup_user_assigned_identity_id = optional(string, null)
    }), null)
  }))
  default = {}
}

variable "postgresql_databases" {
  description = "Map of PostgreSQL database key -> configuration."
  type = map(object({
    name       = string
    server_key = string
    charset    = optional(string, "UTF8")
    collation  = optional(string, "en_US.utf8")
  }))
  default = {}
}

variable "postgresql_configurations" {
  description = "Map of PostgreSQL configuration key -> configuration."
  type = map(object({
    name       = string
    server_key = string
    value      = string
  }))
  default = {}
}

variable "mysql_flexible_servers" {
  description = "Map of MySQL Flexible Server key -> configuration (subnet/DNS keys resolved in root)."
  type = map(object({
    name                         = string
    resource_group_key           = string
    version                      = string
    administrator_login          = string
    administrator_password       = string
    sku_name                     = string
    storage_size_gb              = optional(number, 20)
    storage_auto_grow_enabled    = optional(bool, true)
    storage_iops                 = optional(number, 360)
    backup_retention_days        = optional(number, 7)
    geo_redundant_backup_enabled = optional(bool, false)
    public_network_access        = optional(string, "Disabled")
    delegated_subnet_key         = optional(string, null)
    private_dns_zone_key         = optional(string, null)
    zone                         = optional(string, null)
    high_availability = optional(object({
      mode                      = string
      standby_availability_zone = optional(string, null)
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    customer_managed_key = optional(object({
      key_vault_key_id                     = string
      primary_user_assigned_identity_id    = string
      geo_backup_key_vault_key_id          = optional(string, null)
      geo_backup_user_assigned_identity_id = optional(string, null)
    }), null)
  }))
  default = {}
}

variable "mysql_databases" {
  description = "Map of MySQL database key -> configuration."
  type = map(object({
    name       = string
    server_key = string
    charset    = optional(string, "utf8mb4")
    collation  = optional(string, "utf8mb4_unicode_ci")
  }))
  default = {}
}

variable "cosmosdb_accounts" {
  description = "Map of Cosmos DB account key -> configuration."
  type = map(object({
    name                             = string
    resource_group_key               = string
    offer_type                       = optional(string, "Standard")
    kind                             = optional(string, "GlobalDocumentDB")
    free_tier_enabled                = optional(bool, false)
    public_network_access_enabled    = optional(bool, false)
    local_authentication_enabled     = optional(bool, false)
    automatic_failover_enabled       = optional(bool, false)
    multiple_write_locations_enabled = optional(bool, false)
    minimal_tls_version              = optional(string, "Tls12")
    analytical_storage_enabled       = optional(bool, false)
    consistency_level                = optional(string, "Session")
    max_interval_in_seconds          = optional(number, 5)
    max_staleness_prefix             = optional(number, 100)
    capabilities                     = optional(list(string), [])
    geo_locations = optional(list(object({
      location          = string
      failover_priority = number
      zone_redundant    = optional(bool, false)
    })), [])
    backup = optional(object({
      type                = string
      interval_in_minutes = optional(number, null)
      retention_in_hours  = optional(number, null)
      storage_redundancy  = optional(string, null)
      tier                = optional(string, null)
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "cosmosdb_sql_databases" {
  description = "Map of Cosmos DB SQL database key -> configuration."
  type = map(object({
    name        = string
    account_key = string
    throughput  = optional(number, 400)
  }))
  default = {}
}

variable "cosmosdb_sql_containers" {
  description = "Map of Cosmos DB SQL container key -> configuration."
  type = map(object({
    name                = string
    database_key        = string
    partition_key_paths = list(string)
    throughput          = optional(number, 400)
    default_ttl         = optional(number, null)
  }))
  default = {}
}

variable "managed_redis_instances" {
  description = "Map of Azure Managed Redis instance key -> configuration."
  type = map(object({
    name                      = string
    resource_group_key        = string
    sku_name                  = string
    high_availability_enabled = optional(bool, false)
    public_network_access     = optional(string, "Disabled")
    default_database = optional(object({
      access_keys_authentication_enabled = optional(bool, false)
      client_protocol                    = optional(string, "Encrypted")
      clustering_policy                  = optional(string, "EnterpriseCluster")
      eviction_policy                    = optional(string, "NoEviction")
      geo_replication_group_name         = optional(string, null)
    }), {})
    customer_managed_key = optional(object({
      key_vault_key_id          = string
      user_assigned_identity_id = string
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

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

variable "storage_accounts" {
  description = "Map of PaaS Storage Account key -> configuration."
  type = map(object({
    name                              = string
    resource_group_key                = string
    account_tier                      = optional(string, "Standard")
    account_replication_type          = optional(string, "LRS")
    account_kind                      = optional(string, "StorageV2")
    access_tier                       = optional(string, "Hot")
    min_tls_version                   = optional(string, "TLS1_2")
    public_network_access             = optional(string, "Disabled")
    shared_access_key_enabled         = optional(bool, false)
    allow_nested_items_to_be_public   = optional(bool, false)
    is_hns_enabled                    = optional(bool, false)
    default_to_oauth_authentication   = optional(bool, true)
    local_user_enabled                = optional(bool, false)
    versioning_enabled                = optional(bool, true)
    change_feed_enabled               = optional(bool, false)
    change_feed_retention_in_days     = optional(number, null)
    blob_delete_retention_days        = optional(number, 7)
    container_delete_retention_days   = optional(number, 7)
    infrastructure_encryption_enabled = optional(bool, false)
    network_rules = optional(object({
      default_action             = string
      bypass                     = optional(list(string), ["AzureServices"])
      ip_rules                   = optional(list(string), [])
      virtual_network_subnet_ids = optional(list(string), [])
    }), null)
    customer_managed_key = optional(object({
      key_vault_key_id          = string
      user_assigned_identity_id = string
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "storage_containers" {
  description = "Map of blob container key -> configuration."
  type = map(object({
    name                  = string
    storage_account_key   = string
    container_access_type = optional(string, "private")
  }))
  default = {}
}

variable "storage_file_shares" {
  description = "Map of Azure Files share key -> configuration."
  type = map(object({
    name                = string
    storage_account_key = string
    quota               = number
    access_tier         = optional(string, "TransactionOptimized")
  }))
  default = {}
}

variable "storage_management_policies" {
  description = "Map of storage lifecycle policy key -> configuration."
  type = map(object({
    storage_account_key = string
    rules = list(object({
      name    = string
      enabled = optional(bool, true)
      filters = object({
        prefix_match = optional(list(string), [])
        blob_types   = optional(list(string), ["blockBlob"])
      })
      actions = object({
        base_blob = object({
          tier_to_cool_after_days_since_modification_greater_than    = optional(number, null)
          tier_to_archive_after_days_since_modification_greater_than = optional(number, null)
          delete_after_days_since_modification_greater_than          = optional(number, null)
        })
      })
    }))
  }))
  default = {}
}

variable "app_configuration_stores" {
  description = "Map of App Configuration store key -> configuration."
  type = map(object({
    name                       = string
    resource_group_key         = string
    sku                        = optional(string, "standard")
    local_auth_enabled         = optional(bool, false)
    public_network_access      = optional(string, "Disabled")
    purge_protection_enabled   = optional(bool, true)
    soft_delete_retention_days = optional(number, 7)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "app_configuration_keys" {
  description = "Map of App Configuration key -> configuration (use vault_key_reference for secrets)."
  type = map(object({
    configuration_store_key = string
    key                     = string
    value                   = optional(string, null)
    vault_key_reference     = optional(string, null)
    content_type            = optional(string, null)
    label                   = optional(string, null)
    locked                  = optional(bool, false)
  }))
  default = {}
}

