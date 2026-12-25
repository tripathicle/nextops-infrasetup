
# ============================================================
# PARENT VARIABLES — dev
# ============================================================

# ----------------------------------------------------------
# PROJECT & ENVIRONMENT
# ----------------------------------------------------------

variable "project_name" {
  description = "Project name used in resource naming and tagging."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name)) && length(var.project_name) <= 20
    error_message = "project_name must be lowercase alphanumeric with hyphens, max 20 chars."
  }
}

variable "environment" {
  description = "Deployment environment: dev | stage | prod."
  type        = string

  validation {
    condition     = contains(["dev", "stage", "prod"], var.environment)
    error_message = "environment must be one of: dev, stage, prod."
  }
}

variable "location" {
  description = "Primary Azure region."
  type        = string
  default     = "swedencentral"

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

# ----------------------------------------------------------
# GOVERNANCE TAGS
# ----------------------------------------------------------

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for k, v in var.common_tags :
      length(trimspace(v)) > 0
    ])
    error_message = "All common tag values must be non-empty strings."
  }
}

# ----------------------------------------------------------
# RESOURCE GROUPS
# ----------------------------------------------------------

variable "resource_groups" {
  description = "Map of resource group key -> { name, location }."
  type = map(object({
    name     = string
    location = string
  }))

  validation {
    condition     = length(var.resource_groups) > 0
    error_message = "At least one Resource Group must be defined."
  }

  validation {
    condition = alltrue([
      for key, rg in var.resource_groups :
      can(regex("^[a-zA-Z0-9._-]+$", rg.name)) && length(rg.name) <= 90 && !endswith(rg.name, ".")
    ])
    error_message = "Resource Group names must be valid Azure RG names."
  }

  validation {
    condition     = contains(keys(var.resource_groups), "hub") && contains(keys(var.resource_groups), "spoke")
    error_message = "resource_groups must include both 'hub' and 'spoke' keys."
  }
}

variable "prevent_destroy" {
  description = "When true, Terraform refuses to destroy any Resource Group."
  type        = bool
  default     = true
}

# ----------------------------------------------------------
# STORAGE ACCOUNT
# ----------------------------------------------------------

variable "storage_accounts" {
  description = "Map of storage account key -> configuration."
  type = map(object({
    name                      = string
    resource_group_key        = string
    account_tier              = string
    account_replication_type  = string
    access_tier               = string
    min_tls_version           = string
    public_network_access     = string
    account_kind              = optional(string, "StorageV2")
    is_hns_enabled            = optional(bool, false)
    shared_access_key_enabled = optional(bool, true)
  }))

  validation {
    condition     = length(var.storage_accounts) > 0
    error_message = "At least one storage account must be defined."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      can(regex("^[a-z0-9]{3,24}$", sa.name))
    ])
    error_message = "Every storage account name must be 3-24 chars, lowercase alphanumeric only."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      sa.public_network_access == "Disabled"
    ])
    error_message = "public_network_access must be 'Disabled'."
  }
}

variable "storage_containers" {
  description = "Map of container key -> configuration."
  type = map(object({
    name                  = string
    storage_account_key   = string
    container_access_type = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, c in var.storage_containers :
      c.container_access_type == "private"
    ])
    error_message = "container_access_type must be 'private'."
  }
}

# ----------------------------------------------------------
# VNETS & SUBNETS
# ----------------------------------------------------------

variable "vnets" {
  description = "Map of VNet key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    address_space      = list(string)
  }))

  validation {
    condition     = length(var.vnets) > 0
    error_message = "At least one VNet must be defined."
  }

  validation {
    condition = alltrue([
      for key, vnet in var.vnets :
      length(trimspace(vnet.name)) > 0 && length(vnet.name) <= 80
    ])
    error_message = "Every VNet must define a valid name."
  }

  validation {
    condition = alltrue([
      for key, vnet in var.vnets :
      alltrue([for cidr in vnet.address_space : can(cidrhost(cidr, 0))])
    ])
    error_message = "Every VNet address_space entry must be a valid CIDR."
  }

  validation {
    condition     = contains(keys(var.vnets), "hub") && contains(keys(var.vnets), "spoke")
    error_message = "vnets must include both 'hub' and 'spoke' keys."
  }
}

variable "subnets" {
  description = "Map of subnet key -> configuration."
  type = map(object({
    name               = string
    vnet_key           = string
    resource_group_key = string
    address_prefixes   = list(string)

    private_endpoint_network_policies             = optional(string, "Disabled")
    private_link_service_network_policies_enabled = optional(bool, true)
    default_outbound_access_enabled               = optional(bool, true)
    service_endpoints                             = optional(list(string), [])

    delegations = optional(list(object({
      name         = string
      service_name = string
      actions      = list(string)
    })), [])
  }))

  validation {
    condition     = length(var.subnets) > 0
    error_message = "At least one subnet must be defined."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      alltrue([for cidr in subnet.address_prefixes : can(cidrhost(cidr, 0))])
    ])
    error_message = "Every address_prefixes entry must be a valid CIDR."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      contains(
        ["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"],
        subnet.private_endpoint_network_policies
      )
    ])
    error_message = "private_endpoint_network_policies must be Disabled, Enabled, NetworkSecurityGroupEnabled, or RouteTableEnabled."
  }
}

# ----------------------------------------------------------
# PUBLIC IPs
# ----------------------------------------------------------

variable "public_ips" {
  description = "Map of public IP key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    allocation_method  = string
    sku                = string
    zones              = list(string)

    sku_tier                = optional(string, "Regional")
    ip_version              = optional(string, "IPv4")
    idle_timeout_in_minutes = optional(number, 4)
    domain_name_label       = optional(string, null)
    ddos_protection_mode    = optional(string, "VirtualNetworkInherited")
    ddos_protection_plan_id = optional(string, null)
    ip_tags                 = optional(map(string), null)
  }))

  validation {
    condition     = length(var.public_ips) > 0
    error_message = "At least one Public IP must be defined."
  }

  validation {
    condition = alltrue([
      for key, pip in var.public_ips :
      contains(["Standard", "StandardV2"], pip.sku) && pip.allocation_method == "Static"
    ])
    error_message = "Public IP must be Standard/StandardV2 with Static allocation."
  }
}

# ----------------------------------------------------------
# NSGs & ASSOCIATIONS
# ----------------------------------------------------------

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

  validation {
    condition     = length(var.network_security_groups) > 0
    error_message = "At least one Network Security Group must be defined."
  }
}

variable "nsg_associations" {
  description = "Map of association key -> { subnet_key, nsg_key }."
  type = map(object({
    subnet_key = string
    nsg_key    = string
  }))

  validation {
    condition     = length(var.nsg_associations) > 0
    error_message = "At least one NSG association must be defined."
  }
}

# ----------------------------------------------------------
# ROUTE TABLES & ASSOCIATIONS
# ----------------------------------------------------------

variable "route_tables" {
  description = "Map of route table key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    bgp_route_propagation_enabled = optional(bool, false)
    routes = map(object({
      route_key           = string
      address_prefix      = string
      next_hop_type       = string
      next_hop_ip_address = optional(string, null)
    }))
  }))

  validation {
    condition     = length(var.route_tables) > 0
    error_message = "At least one route table must be defined."
  }
}

variable "route_table_associations" {
  description = "Map of association key -> { subnet_key, route_table_key }."
  type = map(object({
    subnet_key      = string
    route_table_key = string
  }))

  validation {
    condition     = length(var.route_table_associations) > 0
    error_message = "At least one route table association must be defined."
  }
}

# ----------------------------------------------------------
# NETWORK INTERFACES
# ----------------------------------------------------------

variable "network_interfaces" {
  description = "Map of NIC key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    ip_configuration = object({
      name                          = string
      private_ip_address_allocation = string
      private_ip_address            = optional(string, null)
      public_ip_key                 = optional(string, "")
      primary                       = optional(bool, true)
    })
  }))

  validation {
    condition     = length(var.network_interfaces) > 0
    error_message = "At least one Network Interface must be defined."
  }
}

# ----------------------------------------------------------
# VNET PEERING
# ----------------------------------------------------------

variable "vnet_peerings" {
  description = "Map of peering key -> configuration."
  type = map(object({
    name                           = string
    source_vnet_key                = string
    source_vnet_resource_group_key = string
    remote_vnet_key                = string

    allow_virtual_network_access           = optional(bool, true)
    allow_forwarded_traffic                = optional(bool, true)
    allow_gateway_transit                  = optional(bool, false)
    use_remote_gateways                    = optional(bool, false)
    peer_complete_virtual_networks_enabled = optional(bool, true)
    only_ipv6_peering_enabled              = optional(bool, false)
  }))

  validation {
    condition     = length(var.vnet_peerings) > 0
    error_message = "At least one VNet peering must be defined."
  }

  validation {
    condition = alltrue([
      for key, peering in var.vnet_peerings :
      peering.source_vnet_key != peering.remote_vnet_key
    ])
    error_message = "source_vnet_key and remote_vnet_key must be different."
  }
}

# ----------------------------------------------------------
# LINUX VMs
# ----------------------------------------------------------

variable "virtual_machines" {
  description = "Map of Linux VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    zones              = list(string)
    os_type            = string
    size               = string
    admin_username     = string
    admin_ssh_key      = optional(string, null)
    admin_password     = optional(string, null)

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = optional(object({
      caching                = optional(string, "ReadWrite")
      storage_account_type   = optional(string, "StandardSSD_LRS")
      disk_size_gb           = optional(number, 30)
      disk_encryption_set_id = optional(string, null)
    }), {})

    data_disks = list(object({
      name                   = string
      disk_size_gb           = number
      lun                    = number
      caching                = string
      create_option          = string
      storage_account_type   = optional(string, "StandardSSD_LRS")
      disk_encryption_set_id = optional(string, null)
    }))

    custom_data           = optional(string, "")
    disable_password_auth = bool

    boot_diagnostics_enabled      = optional(bool, false)
    availability_set_key          = optional(string, null)
    proximity_placement_group_key = optional(string, null)
    dedicated_host_id             = optional(string, null)
    identity = optional(object({
      type         = string
      identity_key = optional(string, null)
      identity_ids = optional(list(string), [])
    }), null)
  }))
}

# ----------------------------------------------------------
# CREDENTIALS / SSH
# ----------------------------------------------------------

variable "admin_username" {
  description = "Default admin username for Linux VMs."
  type        = string
  default     = "azureuser"

  validation {
    condition     = length(trimspace(var.admin_username)) >= 1 && length(trimspace(var.admin_username)) <= 20 && can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]*$", var.admin_username))
    error_message = "admin_username must be 1-20 alphanumeric characters or hyphens."
  }
}

variable "admin_ssh_public_key" {
  description = "SSH public key for Linux VM administration."
  type        = string
  sensitive   = true

  validation {
    condition = (
      length(trimspace(var.admin_ssh_public_key)) > 0 &&
      (
        startswith(trimspace(var.admin_ssh_public_key), "ssh-rsa") ||
        startswith(trimspace(var.admin_ssh_public_key), "ssh-ed25519") ||
        startswith(trimspace(var.admin_ssh_public_key), "ecdsa-sha2-")
      )
    )
    error_message = "admin_ssh_public_key must be a valid SSH public key."
  }
}

variable "postgresql_admin_password" {
  description = "Admin password for self-managed PostgreSQL VM."
  type        = string
  sensitive   = true
  default     = null

  validation {
    condition     = var.postgresql_admin_password == null || length(trimspace(var.postgresql_admin_password)) > 0
    error_message = "postgresql_admin_password must not be empty when provided."
  }
}

variable "rabbitmq_admin_password" {
  description = "Admin password for self-managed RabbitMQ VM."
  type        = string
  sensitive   = true
  default     = null

  validation {
    condition     = var.rabbitmq_admin_password == null || length(trimspace(var.rabbitmq_admin_password)) > 0
    error_message = "rabbitmq_admin_password must not be empty when provided."
  }
}

# ----------------------------------------------------------
# AZURE FIREWALL
# ----------------------------------------------------------

variable "firewalls" {
  description = "Map of firewall key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    public_ip_key      = string

    sku_name           = optional(string, "AZFW_VNet")
    sku_tier           = optional(string, "Standard")
    firewall_policy_id = optional(string, null)

    private_ip_ranges = optional(list(string), null)
    zones             = optional(list(string), [])

    dns_proxy_enabled = optional(bool, false)
    dns_servers       = optional(list(string), null)
  }))

  validation {
    condition     = length(var.firewalls) > 0
    error_message = "At least one Azure Firewall must be defined."
  }

  # NOTE: firewall_policy_id validation is intentionally in
  # modules/firewall/variables.tf (child module) — parent tfvars has
  # firewall_policy_id = null, injected via merge in main.tf.
}

# ----------------------------------------------------------
# AZURE FIREWALL POLICY
# ----------------------------------------------------------

variable "firewall_policies" {
  description = "Map of Firewall Policy key -> configuration."
  type = map(object({
    name                     = string
    resource_group_key       = string
    sku_tier                 = string
    threat_intelligence_mode = optional(string, "Alert")
    dns_proxy_enabled        = optional(bool, true)
    dns_proxy_ip_addresses   = optional(list(string), [])
    idps_mode                = optional(string, "Deny")
    idps_private_traffic     = optional(bool, false)
    tls_inspection_enabled   = optional(bool, false)
  }))

  validation {
    condition     = length(var.firewall_policies) > 0
    error_message = "At least one Firewall Policy must be defined."
  }
}

variable "firewall_policy_network_rule_collection_groups" {
  description = "Map of Network rule collection group key -> configuration."
  type = map(object({
    name               = string
    policy_key         = string
    resource_group_key = string
    priority           = number

    rule_collections = list(object({
      name     = string
      priority = number
      action   = string

      rules = list(object({
        name                  = string
        description           = optional(string, "")
        protocols             = list(string)
        source_addresses      = optional(list(string), [])
        destination_addresses = optional(list(string), [])
        destination_ports     = list(string)
      }))
    }))
  }))
  default = {}
}

variable "firewall_policy_application_rule_collection_groups" {
  description = "Map of Application rule collection group key -> configuration."
  type = map(object({
    name               = string
    policy_key         = string
    resource_group_key = string
    priority           = number

    rule_collections = list(object({
      name     = string
      priority = number
      action   = string

      rules = list(object({
        name              = string
        description       = optional(string, "")
        source_addresses  = optional(list(string), [])
        destination_fqdns = optional(list(string), [])
        protocols = list(object({
          protocol_type = string
          port          = string
        }))
      }))
    }))
  }))
  default = {}
}

variable "firewall_policy_nat_rule_collection_groups" {
  description = "Map of NAT rule collection group key -> configuration."
  type = map(object({
    name               = string
    policy_key         = string
    resource_group_key = string
    priority           = number

    rule_collections = list(object({
      name     = string
      priority = number
      action   = string

      rules = list(object({
        name                = string
        description         = optional(string, "")
        source_addresses    = optional(list(string), [])
        destination_address = string
        destination_ports   = list(string)
        translated_address  = string
        translated_port     = string
        protocols           = list(string)
      }))
    }))
  }))
  default = {}
}

# ----------------------------------------------------------
# AZURE BASTION
# ----------------------------------------------------------

variable "bastions" {
  description = "Map of Bastion key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    public_ip_key      = string

    sku         = optional(string, "Standard")
    scale_units = optional(number, 2)
    zones       = optional(list(string), ["1", "2", "3"])

    copy_paste_enabled     = optional(bool, true)
    file_copy_enabled      = optional(bool, true)
    ip_connect_enabled     = optional(bool, true)
    shareable_link_enabled = optional(bool, false)
    tunneling_enabled      = optional(bool, true)
  }))

  validation {
    condition     = length(var.bastions) > 0
    error_message = "At least one Bastion must be defined."
  }
}

# ----------------------------------------------------------
# APPLICATION GATEWAY (WAF_v2)
# ----------------------------------------------------------

variable "application_gateways" {
  description = "Map of Application Gateway key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    public_ip_key      = string

    sku_name     = string
    sku_tier     = string
    min_capacity = optional(number, 2)
    max_capacity = optional(number, 10)
    zones        = list(string)

    gateway_ip_configuration_name  = string
    frontend_ip_configuration_name = string
    frontend_port_name             = string
    frontend_port                  = number
    http_listener_name             = string

    backend_pool_name          = string
    backend_ip_addresses       = list(string)
    backend_http_settings_name = string
    backend_http_settings_port = number
    probe_name                 = string
    probe_path                 = string

    request_routing_rule_name     = string
    request_routing_rule_priority = number

    waf_mode             = optional(string, "Prevention")
    waf_rule_set_version = optional(string, "3.2")
  }))

  validation {
    condition     = length(var.application_gateways) > 0
    error_message = "At least one Application Gateway must be defined."
  }

  validation {
    condition = alltrue([
      for key, agw in var.application_gateways :
      contains(["WAF_v2", "Standard_v2"], agw.sku_name)
    ])
    error_message = "Application Gateway sku_name must be 'WAF_v2' or 'Standard_v2'."
  }

  validation {
    condition = alltrue([
      for key, agw in var.application_gateways :
      contains(["Detection", "Prevention"], agw.waf_mode)
    ])
    error_message = "waf_mode must be 'Detection' or 'Prevention'."
  }
}

# ----------------------------------------------------------
# KEY VAULT
# ----------------------------------------------------------

variable "key_vaults" {
  description = "Map of Key Vault key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string

    sku_name = optional(string, "standard")

    soft_delete_retention_days    = optional(number, 90)
    purge_protection_enabled      = optional(bool, true)
    public_network_access_enabled = optional(bool, false)

    enabled_for_disk_encryption     = optional(bool, false)
    enabled_for_deployment          = optional(bool, true)
    enabled_for_template_deployment = optional(bool, true)

    rbac_authorization_enabled = optional(bool, true)
  }))

  validation {
    condition     = length(var.key_vaults) > 0
    error_message = "At least one Key Vault must be defined."
  }
}

# ----------------------------------------------------------
# PRIVATE ENDPOINTS & PRIVATE DNS
# ----------------------------------------------------------

variable "private_endpoints" {
  description = "Map of Private Endpoint key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    private_service_connection = object({
      name                           = string
      private_connection_resource_id = string
      subresource_names              = list(string)
      is_manual_connection           = bool
    })
    private_dns_zone_group = object({
      name         = string
      dns_zone_key = string
    })
  }))
  default = {}
}

variable "private_dns_zones" {
  description = "Map of Private DNS Zone key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
  }))

  validation {
    condition     = length(var.private_dns_zones) > 0
    error_message = "At least one Private DNS Zone must be defined."
  }
}

variable "private_dns_zone_vnet_links" {
  description = "Map of Private DNS Zone VNet Link key -> configuration."
  type = map(object({
    dns_zone_key = string
    vnet_key     = string
    registration = optional(bool, false)
  }))
  default = {}
}

# ----------------------------------------------------------
# DIAGNOSTIC SETTINGS
# ----------------------------------------------------------

variable "diagnostic_settings" {
  description = "Map of Diagnostic Setting key -> configuration."
  type = map(object({
    name                           = string
    target_resource_id             = optional(string, null)
    log_analytics_destination_type = optional(string, "Dedicated")

    metrics = list(object({
      category = string
    }))

    logs = list(object({
      category       = optional(string, null)
      category_group = optional(string, null)
    }))
  }))
  default = {}

  validation {
    condition     = length(var.diagnostic_settings) > 0
    error_message = "At least one Diagnostic Setting must be defined."
  }

  validation {
    condition = alltrue([
      for key, ds in var.diagnostic_settings :
      contains(["Dedicated", "AzureDiagnostics"], ds.log_analytics_destination_type)
    ])
    error_message = "log_analytics_destination_type must be 'Dedicated' or 'AzureDiagnostics'."
  }

  validation {
    condition = alltrue([
      for key, ds in var.diagnostic_settings :
      alltrue([
        for log in ds.logs :
        try(log.category, null) != null || try(log.category_group, null) != null
      ])
    ])
    error_message = "Each log entry must define either category or category_group."
  }
}

# ----------------------------------------------------------
# MONITORING
# ----------------------------------------------------------

variable "monitoring_log_analytics_workspace_name" {
  type = string
}

variable "monitoring_log_analytics_workspace_resource_group_key" {
  type = string
}

variable "monitoring_log_analytics_sku" {
  type    = string
  default = "PerGB2018"
}

variable "monitoring_log_analytics_retention_in_days" {
  type    = number
  default = 30
}

variable "monitoring_application_insights_name" {
  type = string
}

variable "monitoring_application_insights_resource_group_key" {
  type = string
}

variable "monitoring_application_insights_application_type" {
  type    = string
  default = "web"
}

variable "monitoring_application_insights_retention_in_days" {
  type    = number
  default = 90
}

# ----------------------------------------------------------
# BACKUP
# ----------------------------------------------------------

variable "backup_recovery_services_vault_name" {
  type = string
}

variable "backup_recovery_services_vault_resource_group_key" {
  type = string
}

variable "backup_policy_name" {
  type    = string
  default = "daily-24h-retention"
}

variable "backup_policy_type" {
  type    = string
  default = "V1"
}

variable "backup_timezone" {
  type    = string
  default = "Central European Standard Time"
}

variable "backup_frequency" {
  type    = string
  default = "Daily"
}

variable "backup_time" {
  type    = string
  default = "01:00"
}

variable "backup_weekdays" {
  type    = list(string)
  default = ["Sunday"]
}

variable "backup_week_of_month" {
  type    = string
  default = "First"
}

variable "backup_month" {
  type    = string
  default = "January"
}

variable "backup_retention_daily_count" {
  type    = number
  default = 30
}

variable "backup_retention_weekly_count" {
  type    = number
  default = 4
}

variable "backup_retention_monthly_count" {
  type    = number
  default = 0
}

variable "backup_retention_yearly_count" {
  type    = number
  default = 0
}

variable "vm_backup_protection" {
  type = map(object({
    name               = string
    resource_group_key = string
  }))
  default = {}
}

# ----------------------------------------------------------
# POSTGRESQL VM
# ----------------------------------------------------------

variable "postgresql_vms" {
  description = "Map of PostgreSQL VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    vm_size            = string
    admin_username     = string
    os_disk_size_gb    = number
    os_disk_type       = string
    admin_password     = optional(string, null)

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))

    custom_data           = optional(string, "")
    ssh_public_key        = optional(string, null)
    disable_password_auth = bool
  }))
  default = {}
}

# ----------------------------------------------------------
# RABBITMQ VM
# ----------------------------------------------------------

variable "rabbitmq_vms" {
  description = "Map of RabbitMQ VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    vm_size            = string
    admin_username     = string
    os_disk_size_gb    = number
    os_disk_type       = string
    admin_password     = optional(string, null)

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))

    custom_data           = optional(string, "")
    ssh_public_key        = optional(string, null)
    disable_password_auth = bool
  }))
  default = {}
}

# ----------------------------------------------------------
# FRONT DOOR
# ----------------------------------------------------------

variable "front_doors" {
  description = "Map of Front Door key -> configuration."
  type = map(object({
    name                   = string
    resource_group_key     = string
    sku_name               = optional(string, "Standard_AzureFrontDoor")
    frontend_endpoint_name = string

    origin_host_name         = string
    origin_host_header       = optional(string, null)
    origin_http_port         = optional(number, 80)
    origin_https_port        = optional(number, 443)
    origin_certificate_check = optional(bool, false)

    origin_health_probe_protocol = optional(string, "Http")
    origin_health_probe_interval = optional(number, 30)
    origin_health_probe_path     = optional(string, "/healthz")

    supported_protocols    = optional(list(string), ["Http", "Https"])
    forwarding_protocol    = optional(string, "HttpsOnly")
    https_redirect_enabled = optional(bool, true)
  }))
  default = {}
}

# ----------------------------------------------------------
# LOAD BALANCER
# ----------------------------------------------------------

variable "load_balancers" {
  description = "Map of Load Balancer key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    frontend_ip_configuration_name = string
    private_ip_address             = optional(string, null)
    zones                          = optional(list(string), [])

    sku = optional(string, "Standard")

    backend_pool_name = string

    health_probe = object({
      name                = string
      protocol            = string
      port                = number
      request_path        = optional(string, null)
      interval_in_seconds = optional(number, 5)
      number_of_probes    = optional(number, 2)
    })

    load_balancing_rule = object({
      name                    = string
      protocol                = string
      frontend_port           = number
      backend_port            = number
      idle_timeout_in_minutes = optional(number, 4)
    })
  }))
  default = {}
}



# ----------------------------------------------------------
# POSTGRESQL FLEXIBLE SERVER (PaaS)
# ----------------------------------------------------------

variable "postgresql_flexible_servers" {
  description = "Map of PostgreSQL Flexible Server key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    version                       = string
    administrator_login           = string
    administrator_password        = optional(string, null)
    sku_name                      = string
    storage_mb                    = number
    backup_retention_days         = optional(number, 7)
    geo_redundant_backup_enabled  = optional(bool, false)
    public_network_access_enabled = optional(bool, true)
    zone                          = optional(string, null)
  }))
  default = {}

  validation {
    condition     = length(var.postgresql_flexible_servers) > 0
    error_message = "At least one PostgreSQL Flexible Server must be defined."
  }

  validation {
    condition = alltrue([
      for key, srv in var.postgresql_flexible_servers :
      can(regex("^[a-z0-9-]{3,63}$", srv.name))
    ])
    error_message = "PostgreSQL server name must be 3-63 chars, lowercase alphanumeric and hyphens only."
  }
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

# ----------------------------------------------------------
# MYSQL VM
# ----------------------------------------------------------

variable "mysql_vms" {
  description = "Map of MySQL VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    vm_size            = string
    admin_username     = string
    os_disk_size_gb    = number
    os_disk_type       = string
    admin_password     = optional(string, null)

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))

    custom_data           = optional(string, "")
    ssh_public_key        = optional(string, null)
    disable_password_auth = bool
  }))
  default = {}
}

variable "mysql_admin_password" {
  description = "Admin password for self-managed MySQL VM."
  type        = string
  sensitive   = true
  default     = null

  validation {
    condition     = var.mysql_admin_password == null || length(trimspace(var.mysql_admin_password)) > 0
    error_message = "mysql_admin_password must not be empty when provided."
  }
}

# ----------------------------------------------------------
# MYSQL FLEXIBLE SERVER (PaaS)
# ----------------------------------------------------------

variable "mysql_flexible_servers" {
  description = "Map of MySQL Flexible Server key -> configuration."
  type = map(object({
    name                         = string
    resource_group_key           = string
    version                      = string
    administrator_login          = string
    administrator_password       = optional(string, null)
    sku_name                     = string
    storage_size_gb              = number
    storage_auto_grow_enabled    = optional(bool, true)
    storage_iops                 = optional(number, 360)
    backup_retention_days        = optional(number, 7)
    geo_redundant_backup_enabled = optional(bool, false)
    public_network_access        = optional(string, "Enabled")
    zone                         = optional(string, null)
  }))
  default = {}

  validation {
    condition     = length(var.mysql_flexible_servers) > 0
    error_message = "At least one MySQL Flexible Server must be defined."
  }

  validation {
    condition = alltrue([
      for key, srv in var.mysql_flexible_servers :
      can(regex("^[a-z0-9-]{3,63}$", srv.name))
    ])
    error_message = "MySQL server name must be 3-63 chars, lowercase alphanumeric and hyphens only."
  }

  validation {
    condition = alltrue([
      for key, srv in var.mysql_flexible_servers :
      contains(["Enabled", "Disabled"], srv.public_network_access)
    ])
    error_message = "public_network_access must be 'Enabled' or 'Disabled'."
  }
}

variable "mysql_databases" {
  description = "Map of MySQL database key -> configuration."
  type = map(object({
    name       = string
    server_key = string
    charset    = optional(string, "utf8")
    collation  = optional(string, "utf8_unicode_ci")
  }))
  default = {}
}


# ----------------------------------------------------------
# VM SCALE SET (VMSS)
# ----------------------------------------------------------

variable "vmss_scale_sets" {
  description = "Map of VMSS key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    sku           = string
    instances     = number
    upgrade_mode  = optional(string, "Automatic")
    overprovision = optional(bool, true)

    admin_username        = string
    admin_password        = optional(string, null)
    disable_password_auth = bool
    ssh_public_key        = optional(string, null)

    zones = optional(list(string), ["1", "2", "3"])

    automatic_instance_repair_enabled = optional(bool, false)
    boot_diagnostics_enabled          = optional(bool, true)

    load_balancer_backend_pool_ids = optional(list(string), [])

    proximity_placement_group_key = optional(string, null)

    identity = optional(object({
      type         = string
      identity_key = optional(string, null)
      identity_ids = optional(list(string), [])
    }), null)

    data_disks = optional(list(object({
      name                   = string
      caching                = string
      create_option          = optional(string, "Empty")
      disk_size_gb           = number
      lun                    = number
      storage_account_type   = string
      disk_encryption_set_id = optional(string, null)
    })), [])

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = object({
      storage_account_type   = string
      caching                = string
      disk_size_gb           = number
      disk_encryption_set_id = optional(string, null)
    })

    custom_data = optional(string, "")
  }))
  default = {}
}
# ----------------------------------------------------------
# MANAGED IDENTITY + RBAC
# ----------------------------------------------------------

variable "user_assigned_identities" {
  description = "Map of user-assigned identity key -> { name, resource_group_key }."
  type = map(object({
    name               = string
    resource_group_key = string
  }))
  default = {}
}

variable "role_assignments" {
  description = "Map of role assignment key -> least-privilege role assignment."
  type = map(object({
    scope                            = optional(string, null)
    resource_group_key               = optional(string, null)
    principal_id                     = optional(string, null)
    identity_key                     = optional(string, null)
    role_definition_name             = optional(string, null)
    role_definition_id               = optional(string, null)
    principal_type                   = optional(string, "ServicePrincipal")
    condition                        = optional(string, null)
    condition_version                = optional(string, null)
    description                      = optional(string, null)
    skip_service_principal_aad_check = optional(bool, false)
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, ra in var.role_assignments :
      (ra.scope != null) != (ra.resource_group_key != null) &&
      (ra.principal_id != null) != (ra.identity_key != null)
    ])
    error_message = "Each role assignment must specify exactly one of scope/resource_group_key and principal_id/identity_key."
  }

  validation {
    condition = alltrue([
      for key, ra in var.role_assignments :
      (ra.role_definition_name != null) != (ra.role_definition_id != null)
    ])
    error_message = "Each role assignment must specify exactly one of role_definition_name or role_definition_id."
  }

  validation {
    condition = alltrue([
      for key, ra in var.role_assignments :
      ra.role_definition_name == null || !contains(["Owner", "Contributor", "User Access Administrator"], ra.role_definition_name)
    ])
    error_message = "Broad roles Owner/Contributor/User Access Administrator are not allowed; use a least-privilege role."
  }
}

# ----------------------------------------------------------
# CUSTOMER-MANAGED KEY / DISK ENCRYPTION
# ----------------------------------------------------------

variable "key_vault_keys" {
  description = "Map of Key Vault key -> key configuration against an existing key vault key."
  type = map(object({
    name            = string
    key_vault_key   = string
    key_type        = optional(string, "RSA")
    key_size        = optional(number, 2048)
    key_opts        = optional(list(string), ["decrypt", "encrypt", "sign", "unwrapKey", "verify", "wrapKey"])
    expiration_date = optional(string, null)
    not_before_date = optional(string, null)
  }))
  default = {}
}

variable "disk_encryption_sets" {
  description = "Map of Disk Encryption Set key -> customer-managed key configuration."
  type = map(object({
    name                      = string
    resource_group_key        = string
    key_vault_key             = string
    identity_type             = optional(string, "SystemAssigned")
    identity_ids              = optional(list(string), [])
    auto_key_rotation_enabled = optional(bool, false)
    encryption_type           = optional(string, "EncryptionAtRestWithCustomerKey")
  }))
  default = {}
}

# ----------------------------------------------------------
# WINDOWS VIRTUAL MACHINES
# ----------------------------------------------------------

variable "windows_virtual_machines" {
  description = "Map of Windows VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    zones              = optional(list(string), ["1"])
    size               = string
    admin_username     = string
    admin_password     = string

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = optional(object({
      caching                = optional(string, "ReadWrite")
      storage_account_type   = optional(string, "StandardSSD_LRS")
      disk_size_gb           = optional(number, 30)
      disk_encryption_set_id = optional(string, null)
    }), {})

    data_disks = optional(list(object({
      name                   = string
      disk_size_gb           = number
      lun                    = number
      caching                = string
      create_option          = optional(string, "Empty")
      storage_account_type   = optional(string, "StandardSSD_LRS")
      disk_encryption_set_id = optional(string, null)
    })), [])

    custom_data                = optional(string, "")
    automatic_updates_enabled  = optional(bool, true)
    patch_mode                 = optional(string, "AutomaticByOS")
    provision_vm_agent         = optional(bool, true)
    allow_extension_operations = optional(bool, true)
    secure_boot_enabled        = optional(bool, false)
    vtpm_enabled               = optional(bool, false)
    boot_diagnostics_enabled   = optional(bool, false)
    license_type               = optional(string, null)
    timezone                   = optional(string, null)
    computer_name              = optional(string, null)

    availability_set_key          = optional(string, null)
    proximity_placement_group_key = optional(string, null)
    dedicated_host_id             = optional(string, null)

    identity = optional(object({
      type         = string
      identity_key = optional(string, null)
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "windows_vmss_scale_sets" {
  description = "Map of Windows VMSS key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    sku                = string
    instances          = number

    upgrade_mode                      = optional(string, "Automatic")
    overprovision                     = optional(bool, true)
    zone_balance                      = optional(bool, true)
    zones                             = optional(list(string), ["1", "2", "3"])
    automatic_instance_repair_enabled = optional(bool, false)
    load_balancer_backend_pool_ids    = optional(list(string), [])
    proximity_placement_group_key     = optional(string, null)

    admin_username       = string
    admin_password       = string
    computer_name_prefix = optional(string, null)
    custom_data          = optional(string, "")

    secure_boot_enabled      = optional(bool, false)
    vtpm_enabled             = optional(bool, false)
    boot_diagnostics_enabled = optional(bool, false)
    license_type             = optional(string, null)
    timezone                 = optional(string, null)

    identity = optional(object({
      type         = string
      identity_key = optional(string, null)
      identity_ids = optional(list(string), [])
    }), null)

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = object({
      storage_account_type   = optional(string, "StandardSSD_LRS")
      caching                = optional(string, "ReadWrite")
      disk_size_gb           = optional(number, 30)
      disk_encryption_set_id = optional(string, null)
    })

    data_disks = optional(list(object({
      name                   = string
      caching                = string
      create_option          = optional(string, "Empty")
      disk_size_gb           = number
      lun                    = number
      storage_account_type   = string
      disk_encryption_set_id = optional(string, null)
    })), [])
  }))
  default = {}
}

# ----------------------------------------------------------
# COMPUTE GALLERY
# ----------------------------------------------------------

variable "compute_galleries" {
  description = "Map of Compute Gallery key -> gallery, image definitions and versions."
  type = map(object({
    name               = string
    resource_group_key = string
    description        = optional(string, "")
    sharing_permission = optional(string, "Private")
    community_gallery = optional(object({
      eula            = string
      prefix          = string
      publisher_email = string
      publisher_uri   = string
    }), null)
    images = optional(map(object({
      name        = string
      os_type     = string
      description = optional(string, "")
      identifier = object({
        publisher = string
        offer     = string
        sku       = string
      })
      architecture                        = optional(string, "x64")
      hyper_v_generation                  = optional(string, "V1")
      specialized                         = optional(bool, false)
      trusted_launch_enabled              = optional(bool, false)
      accelerated_network_support_enabled = optional(bool, false)
      versions = optional(map(object({
        name                = string
        managed_image_id    = optional(string, null)
        os_disk_snapshot_id = optional(string, null)
        blob_uri            = optional(string, null)
        storage_account_id  = optional(string, null)
        exclude_from_latest = optional(bool, false)
        end_of_life_date    = optional(string, null)
        target_regions = list(object({
          name                   = string
          regional_replica_count = optional(number, 1)
          disk_encryption_set_id = optional(string, null)
          storage_account_type   = optional(string, "Standard_LRS")
        }))
      })), {})
    })), {})
  }))
  default = {}
}

# ----------------------------------------------------------
# VM EXTENSIONS + MONITORING DATA COLLECTION
# ----------------------------------------------------------

variable "vm_extensions" {
  description = "Map of extension key -> VM extension attached to a configured VM key."
  type = map(object({
    name                        = string
    vm_key                      = string
    publisher                   = string
    type                        = string
    type_handler_version        = string
    auto_upgrade_minor_version  = optional(bool, true)
    automatic_upgrade_enabled   = optional(bool, true)
    settings                    = optional(string, null)
    protected_settings          = optional(string, null)
    provision_after_extensions  = optional(list(string), [])
    failure_suppression_enabled = optional(bool, false)
  }))
  default = {}
}

variable "vmss_extensions" {
  description = "Map of extension key -> VMSS extension attached to a configured VMSS key."
  type = map(object({
    name                        = string
    vmss_key                    = string
    publisher                   = string
    type                        = string
    type_handler_version        = string
    auto_upgrade_minor_version  = optional(bool, true)
    automatic_upgrade_enabled   = optional(bool, true)
    settings                    = optional(string, null)
    protected_settings          = optional(string, null)
    provision_after_extensions  = optional(list(string), [])
    failure_suppression_enabled = optional(bool, false)
  }))
  default = {}
}

variable "data_collection_rules" {
  description = "Map of Data Collection Rule key -> configuration."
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

  validation {
    condition = alltrue([
      for key, dcr in var.data_collection_rules :
      dcr.identity == null || (
        contains(["SystemAssigned", "UserAssigned"], dcr.identity.type) &&
        (dcr.identity.type != "UserAssigned" || length(dcr.identity.identity_ids) > 0)
      )
    ])
    error_message = "DCR identity type must be SystemAssigned or UserAssigned; identity_ids is required for UserAssigned."
  }
}

variable "data_collection_rule_associations" {
  description = "Map of DCR association key -> target VM/VMSS or explicit resource id."
  type = map(object({
    name                        = string
    target_resource_id          = optional(string, null)
    target_vm_key               = optional(string, null)
    target_vmss_key             = optional(string, null)
    data_collection_rule_key    = optional(string, null)
    data_collection_endpoint_id = optional(string, null)
    description                 = optional(string, null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, a in var.data_collection_rule_associations :
      length([for target in [a.target_resource_id, a.target_vm_key, a.target_vmss_key] : target if target != null]) == 1
    ])
    error_message = "Each association must specify exactly one of target_resource_id, target_vm_key or target_vmss_key."
  }
}

# ----------------------------------------------------------
# AVAILABILITY, SNAPSHOTS, DEDICATED HOSTS
# ----------------------------------------------------------

variable "proximity_placement_groups" {
  description = "Map of Proximity Placement Group key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    allowed_vm_sizes   = optional(list(string), [])
    zone               = optional(string, null)
  }))
  default = {}
}

variable "availability_sets" {
  description = "Map of Availability Set key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    platform_update_domain_count  = optional(number, 5)
    platform_fault_domain_count   = optional(number, 3)
    proximity_placement_group_key = optional(string, null)
    managed                       = optional(bool, true)
  }))
  default = {}
}

variable "disk_snapshots" {
  description = "Map of disk snapshot key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    create_option                 = optional(string, "Copy")
    source_resource_id            = optional(string, null)
    source_uri                    = optional(string, null)
    storage_account_id            = optional(string, null)
    disk_size_gb                  = optional(number, null)
    incremental_enabled           = optional(bool, true)
    network_access_policy         = optional(string, "DenyAll")
    public_network_access_enabled = optional(bool, false)
    encryption_settings = optional(object({
      disk_encryption_key = object({
        secret_url      = string
        source_vault_id = string
      })
      key_encryption_key = optional(object({
        key_url         = string
        source_vault_id = string
      }), null)
    }), null)
  }))
  default = {}
}

variable "dedicated_host_groups" {
  description = "Map of Dedicated Host Group key -> configuration including optional hosts."
  type = map(object({
    name                        = string
    resource_group_key          = string
    platform_fault_domain_count = optional(number, 2)
    automatic_placement_enabled = optional(bool, false)
    zone                        = optional(string, null)
    hosts = optional(list(object({
      name                    = string
      sku_name                = string
      platform_fault_domain   = number
      auto_replace_on_failure = optional(bool, true)
      license_type            = optional(string, null)
    })), [])
  }))
  default = {}
}

# ----------------------------------------------------------
# GOVERNANCE — POLICY + BUDGETS
# ----------------------------------------------------------

variable "policy_definitions" {
  description = "Map of custom Azure Policy definition key -> configuration."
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

  validation {
    condition = alltrue([
      for key, definition in var.policy_definitions :
      can(jsondecode(definition.policy_rule)) &&
      (definition.metadata == null || can(jsondecode(definition.metadata))) &&
      (definition.parameters == null || can(jsondecode(definition.parameters)))
    ])
    error_message = "Policy definition policy_rule, metadata and parameters must be valid JSON."
  }
}

variable "policy_assignments" {
  description = "Map of resource group policy assignment key -> configuration."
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

  validation {
    condition = alltrue([
      for key, assignment in var.policy_assignments :
      (assignment.metadata == null || can(jsondecode(assignment.metadata))) &&
      (assignment.parameters == null || can(jsondecode(assignment.parameters))) &&
      (
        assignment.identity == null || (
          contains(["SystemAssigned", "UserAssigned"], assignment.identity.type) &&
          (assignment.identity.type != "UserAssigned" || length(assignment.identity.identity_ids) > 0)
        )
      )
    ])
    error_message = "Policy assignment metadata/parameters must be valid JSON and identity must be SystemAssigned or UserAssigned."
  }
}

variable "resource_group_budgets" {
  description = "Map of budget key -> resource group consumption budget configuration."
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

  validation {
    condition = alltrue([
      for key, budget in var.resource_group_budgets :
      budget.amount > 0 &&
      length(budget.notifications) > 0 &&
      alltrue([
        for n in budget.notifications :
        n.threshold >= 0 && n.threshold <= 1000 &&
        contains(["EqualTo", "GreaterThan", "GreaterThanOrEqualTo"], n.operator) &&
        contains(["Actual", "Forecasted"], n.threshold_type) &&
        (length(n.contact_emails) > 0 || length(n.contact_groups) > 0 || length(n.contact_roles) > 0)
      ])
    ])
    error_message = "Budgets require a positive amount and notifications with valid thresholds, operators, threshold type, and at least one contact."
  }
}
