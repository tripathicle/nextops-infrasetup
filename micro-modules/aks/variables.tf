variable "kubernetes_clusters" {
  description = "Map of AKS cluster key -> configuration."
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
      vnet_subnet_id               = string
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
  description = "Map of additional AKS node pool key -> configuration."
  type = map(object({
    name                 = string
    cluster_key          = string
    vm_size              = string
    mode                 = optional(string, "User")
    node_count           = optional(number, 1)
    auto_scaling_enabled = optional(bool, false)
    min_count            = optional(number, null)
    max_count            = optional(number, null)
    vnet_subnet_id       = string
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

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "log_analytics_workspaces" {
  description = "Map of Log Analytics workspace key -> { id, name }."
  type = map(object({
    id   = string
    name = string
  }))
  default = {}
}

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}
