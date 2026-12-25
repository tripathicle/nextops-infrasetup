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
  description = "Map of Backup Vault key -> configuration for AKS backup."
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

variable "kubernetes_backup_requests" {
  description = "Map of AKS backup request key -> logical vault_key/cluster_key references."
  type = map(object({
    name                              = string
    resource_group_key                = string
    vault_key                         = string
    cluster_key                       = string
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

variable "private_dns_zones" {
  description = "Map of Private DNS zone key -> { name, resource_group_key }."
  type = map(object({
    name               = string
    resource_group_key = string
  }))
  default = {}
}

variable "private_endpoint_requests" {
  description = "Map of Private Endpoint key -> request referencing logical subnet_key and target_type/target_key (acr, key_vault)."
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

variable "public_ips" {
  description = "Map of public IP key -> configuration for Application Gateway frontends."
  type = map(object({
    name                    = string
    resource_group_key      = string
    allocation_method       = optional(string, "Static")
    sku                     = optional(string, "Standard")
    zones                   = optional(list(string), [])
    sku_tier                = optional(string, "Regional")
    ip_version              = optional(string, "IPv4")
    idle_timeout_in_minutes = optional(number, 4)
    domain_name_label       = optional(string, null)
    ddos_protection_mode    = optional(string, "VirtualNetworkInherited")
    ddos_protection_plan_id = optional(string, null)
  }))
  default = {}
}

variable "kubernetes_clusters" {
  description = "Map of AKS cluster key -> configuration (subnet_key resolved in root)."
  type = map(object({
    name                               = string
    resource_group_key                 = string
    dns_prefix                         = string
    kubernetes_version                 = optional(string, null)
    sku_tier                           = optional(string, "Free")
    private_cluster_enabled            = optional(bool, true)
    private_dns_zone_id                = optional(string, "System")
    oidc_issuer_enabled                = optional(bool, true)
    workload_identity_enabled          = optional(bool, true)
    local_account_disabled             = optional(bool, true)
    role_based_access_control_enabled  = optional(bool, true)
    azure_rbac_enabled                 = optional(bool, true)
    network_plugin                     = optional(string, "azure")
    network_policy                     = optional(string, "azure")
    outbound_type                      = optional(string, "userDefinedRouting")
    service_cidr                       = optional(string, null)
    dns_service_ip                     = optional(string, null)
    node_resource_group                = optional(string, null)
    api_server_authorized_ip_ranges    = optional(list(string), [])
    automatic_upgrade_channel          = optional(string, null)
    node_os_upgrade_channel            = optional(string, null)
    log_analytics_workspace_key        = optional(string, null)
    oms_agent_enabled                  = optional(bool, false)
    key_vault_secrets_provider_enabled = optional(bool, false)
    key_vault_secret_rotation_enabled  = optional(bool, true)
    key_vault_secret_rotation_interval = optional(string, "2m")
    workload_autoscaler = optional(object({
      keda_enabled                    = optional(bool, false)
      vertical_pod_autoscaler_enabled = optional(bool, false)
    }), null)
    service_mesh = optional(object({
      mode                             = string
      revisions                        = list(string)
      external_ingress_gateway_enabled = optional(bool, false)
      internal_ingress_gateway_enabled = optional(bool, true)
      certificate_authority = optional(object({
        key_vault_id           = string
        root_cert_object_name  = string
        cert_chain_object_name = string
        cert_object_name       = string
        key_object_name        = string
      }), null)
    }), null)
    ingress_application_gateway = optional(object({
      gateway_id   = optional(string, null)
      gateway_name = optional(string, null)
      subnet_cidr  = optional(string, null)
      subnet_id    = optional(string, null)
    }), null)
    node_provisioning_profile = optional(object({
      default_node_pools = optional(string, null)
      mode               = optional(string, null)
    }), null)
    create_kubelet_identity = optional(bool, false)
    kubelet_identity = optional(object({
      client_id                 = string
      object_id                 = string
      user_assigned_identity_id = string
    }), null)
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), { type = "SystemAssigned" })
    default_node_pool = object({
      name                         = string
      vm_size                      = string
      node_count                   = optional(number, 1)
      auto_scaling_enabled         = optional(bool, false)
      min_count                    = optional(number, null)
      max_count                    = optional(number, null)
      subnet_key                   = string
      os_disk_size_gb              = optional(number, 128)
      os_disk_type                 = optional(string, "Managed")
      zones                        = optional(list(string), [])
      node_labels                  = optional(map(string), {})
      max_pods                     = optional(number, 30)
      only_critical_addons_enabled = optional(bool, false)
    })
  }))
  default = {}
}

variable "node_pools" {
  description = "Map of additional AKS node pool key -> configuration (subnet_key resolved in root)."
  type = map(object({
    name                 = string
    cluster_key          = string
    vm_size              = string
    mode                 = optional(string, "User")
    node_count           = optional(number, 1)
    auto_scaling_enabled = optional(bool, false)
    min_count            = optional(number, null)
    max_count            = optional(number, null)
    subnet_key           = string
    os_disk_size_gb      = optional(number, 128)
    os_disk_type         = optional(string, "Managed")
    os_type              = optional(string, "Linux")
    priority             = optional(string, "Regular")
    zones                = optional(list(string), [])
    node_labels          = optional(map(string), {})
    node_taints          = optional(list(string), [])
    max_pods             = optional(number, 30)
  }))
  default = {}
}

variable "container_registries" {
  description = "Map of Azure Container Registry key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    sku                           = optional(string, "Premium")
    admin_enabled                 = optional(bool, false)
    zone_redundancy_enabled       = optional(bool, false)
    data_endpoint_enabled         = optional(bool, false)
    export_policy_enabled         = optional(bool, false)
    public_network_access_enabled = optional(bool, false)
    network_rule_set = optional(object({
      default_action = optional(string, "Deny")
      ip_rule        = optional(list(object({ action = string, ip_rule = string })), [])
    }), null)
    georeplications = optional(list(object({
      location                        = string
      zone_redundancy_enabled         = optional(bool, false)
      global_endpoint_routing_enabled = optional(bool, true)
    })), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), { type = "SystemAssigned" })
    tags = optional(map(string), {})
  }))
  default = {}
}

variable "managed_identities" {
  description = "Map of user-assigned managed identity key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    tags               = optional(map(string), {})
  }))
  default = {}
}

variable "federated_identity_credential_requests" {
  description = "Map of federated identity credential key -> logical cluster_key/identity_key references."
  type = map(object({
    name         = string
    identity_key = string
    cluster_key  = string
    subject      = string
    audience     = optional(list(string), ["api://AzureADTokenExchange"])
  }))
  default = {}
}

variable "role_assignment_requests" {
  description = "Map of role assignment key -> logical scope/principal references for least-privilege RBAC."
  type = map(object({
    scope_type           = string
    scope_key            = string
    role_definition_name = string
    principal_source     = string
    principal_key        = optional(string, "main")
  }))
  default = {}
}

variable "application_gateways" {
  description = "Map of ingress Application Gateway key -> configuration (L7 ingress/WAF v2)."
  type = map(object({
    name               = string
    resource_group_key = string
    sku_name           = optional(string, "WAF_v2")
    sku_tier           = optional(string, "WAF_v2")
    autoscale = optional(object({
      min_capacity = number
      max_capacity = number
    }), { min_capacity = 1, max_capacity = 3 })
    zones              = optional(list(string), [])
    firewall_policy_id = optional(string, null)
    waf_configuration = optional(object({
      enabled                  = optional(bool, true)
      firewall_mode            = optional(string, "Prevention")
      rule_set_type            = optional(string, "OWASP")
      rule_set_version         = string
      file_upload_limit_mb     = optional(number, 100)
      max_request_body_size_kb = optional(number, 128)
      request_body_check       = optional(bool, true)
    }), null)
    gateway_ip_configuration = object({
      name       = string
      subnet_key = string
    })
    frontend_ip_configuration = object({
      name                          = string
      public_ip_key                 = optional(string, null)
      private_ip_address            = optional(string, null)
      private_ip_address_allocation = optional(string, "Dynamic")
      subnet_key                    = optional(string, null)
    })
    frontend_ports = list(object({
      name = string
      port = number
    }))
    backend_address_pools = list(object({
      name         = string
      fqdns        = optional(list(string), [])
      ip_addresses = optional(list(string), [])
    }))
    backend_http_settings = list(object({
      name                  = string
      port                  = number
      protocol              = string
      cookie_based_affinity = optional(string, "Disabled")
      request_timeout       = optional(number, 20)
      host_name             = optional(string, null)
    }))
    http_listeners = list(object({
      name                           = string
      frontend_ip_configuration_name = string
      frontend_port_name             = string
      protocol                       = string
      host_name                      = optional(string, null)
      ssl_certificate_name           = optional(string, null)
      firewall_policy_id             = optional(string, null)
    }))
    ssl_certificates = optional(list(object({
      name                = string
      key_vault_secret_id = string
    })), [])
    request_routing_rules = list(object({
      name                       = string
      rule_type                  = optional(string, "Basic")
      priority                   = number
      http_listener_name         = string
      backend_address_pool_name  = optional(string, null)
      backend_http_settings_name = optional(string, null)
    }))
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}
