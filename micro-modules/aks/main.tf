# Reusable AKS module: private cluster by default, Entra ID RBAC, OIDC +
# workload identity, optional service mesh (Istio add-on), Key Vault CSI
# provider, Container Insights, cluster autoscaler/KEDA/VPA and node pools.

data "azurerm_client_config" "current" {}

locals {
  kubelet_identities = {
    for key, cluster in var.kubernetes_clusters : key => (
      cluster.create_kubelet_identity ? {
        client_id                 = azurerm_user_assigned_identity.kubelet[key].client_id
        object_id                 = azurerm_user_assigned_identity.kubelet[key].principal_id
        user_assigned_identity_id = azurerm_user_assigned_identity.kubelet[key].id
      } : cluster.kubelet_identity
    )
  }
}

resource "azurerm_user_assigned_identity" "kubelet" {
  for_each = { for key, cluster in var.kubernetes_clusters : key => cluster if cluster.create_kubelet_identity }

  name                = "${each.value.name}-kubelet"
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  tags                = var.common_tags
}

resource "azurerm_kubernetes_cluster" "this" {
  for_each = var.kubernetes_clusters

  name                              = each.value.name
  resource_group_name               = var.resource_groups[each.value.resource_group_key].name
  location                          = var.resource_groups[each.value.resource_group_key].location
  dns_prefix                        = each.value.dns_prefix
  kubernetes_version                = each.value.kubernetes_version
  sku_tier                          = each.value.sku_tier
  private_cluster_enabled           = each.value.private_cluster_enabled
  private_dns_zone_id               = each.value.private_cluster_enabled ? each.value.private_dns_zone_id : null
  oidc_issuer_enabled               = each.value.oidc_issuer_enabled
  workload_identity_enabled         = each.value.workload_identity_enabled
  local_account_disabled            = each.value.local_account_disabled
  role_based_access_control_enabled = each.value.role_based_access_control_enabled
  node_resource_group               = each.value.node_resource_group
  automatic_upgrade_channel         = each.value.automatic_upgrade_channel
  node_os_upgrade_channel           = each.value.node_os_upgrade_channel

  default_node_pool {
    name                         = each.value.default_node_pool.name
    vm_size                      = each.value.default_node_pool.vm_size
    node_count                   = each.value.default_node_pool.auto_scaling_enabled ? null : each.value.default_node_pool.node_count
    auto_scaling_enabled         = each.value.default_node_pool.auto_scaling_enabled
    min_count                    = each.value.default_node_pool.auto_scaling_enabled ? each.value.default_node_pool.min_count : null
    max_count                    = each.value.default_node_pool.auto_scaling_enabled ? each.value.default_node_pool.max_count : null
    vnet_subnet_id               = each.value.default_node_pool.vnet_subnet_id
    os_disk_size_gb              = each.value.default_node_pool.os_disk_size_gb
    os_disk_type                 = each.value.default_node_pool.os_disk_type
    zones                        = length(each.value.default_node_pool.zones) > 0 ? each.value.default_node_pool.zones : null
    node_labels                  = each.value.default_node_pool.node_labels
    max_pods                     = each.value.default_node_pool.max_pods
    only_critical_addons_enabled = each.value.default_node_pool.only_critical_addons_enabled
  }

  identity {
    type         = each.value.identity.type
    identity_ids = each.value.identity.type == "UserAssigned" ? each.value.identity.identity_ids : null
  }

  dynamic "kubelet_identity" {
    for_each = local.kubelet_identities[each.key] == null ? [] : [local.kubelet_identities[each.key]]
    content {
      client_id                 = kubelet_identity.value.client_id
      object_id                 = kubelet_identity.value.object_id
      user_assigned_identity_id = kubelet_identity.value.user_assigned_identity_id
    }
  }

  network_profile {
    network_plugin = each.value.network_plugin
    network_policy = each.value.network_policy
    outbound_type  = each.value.outbound_type
    service_cidr   = each.value.service_cidr
    dns_service_ip = each.value.dns_service_ip
  }

  dynamic "api_server_access_profile" {
    for_each = length(each.value.api_server_authorized_ip_ranges) > 0 ? [each.value.api_server_authorized_ip_ranges] : []
    content {
      authorized_ip_ranges = api_server_access_profile.value
    }
  }

  dynamic "azure_active_directory_role_based_access_control" {
    for_each = each.value.role_based_access_control_enabled ? [each.value.azure_rbac_enabled] : []
    content {
      azure_rbac_enabled = azure_active_directory_role_based_access_control.value
      tenant_id          = data.azurerm_client_config.current.tenant_id
    }
  }

  dynamic "service_mesh_profile" {
    for_each = each.value.service_mesh == null ? [] : [each.value.service_mesh]
    content {
      mode                             = service_mesh_profile.value.mode
      revisions                        = service_mesh_profile.value.revisions
      external_ingress_gateway_enabled = service_mesh_profile.value.external_ingress_gateway_enabled
      internal_ingress_gateway_enabled = service_mesh_profile.value.internal_ingress_gateway_enabled

      dynamic "certificate_authority" {
        for_each = service_mesh_profile.value.certificate_authority == null ? [] : [service_mesh_profile.value.certificate_authority]
        content {
          key_vault_id           = certificate_authority.value.key_vault_id
          root_cert_object_name  = certificate_authority.value.root_cert_object_name
          cert_chain_object_name = certificate_authority.value.cert_chain_object_name
          cert_object_name       = certificate_authority.value.cert_object_name
          key_object_name        = certificate_authority.value.key_object_name
        }
      }
    }
  }

  dynamic "key_vault_secrets_provider" {
    for_each = each.value.key_vault_secrets_provider_enabled ? [each.value] : []
    content {
      secret_rotation_enabled  = key_vault_secrets_provider.value.key_vault_secret_rotation_enabled
      secret_rotation_interval = key_vault_secrets_provider.value.key_vault_secret_rotation_interval
    }
  }

  dynamic "workload_autoscaler_profile" {
    for_each = each.value.workload_autoscaler == null ? [] : [each.value.workload_autoscaler]
    content {
      keda_enabled                    = workload_autoscaler_profile.value.keda_enabled
      vertical_pod_autoscaler_enabled = workload_autoscaler_profile.value.vertical_pod_autoscaler_enabled
    }
  }

  dynamic "oms_agent" {
    for_each = each.value.oms_agent_enabled ? [each.value] : []
    content {
      log_analytics_workspace_id = var.log_analytics_workspaces[oms_agent.value.log_analytics_workspace_key].id
    }
  }

  dynamic "node_provisioning_profile" {
    for_each = [each.value.node_provisioning_profile == null ? {} : each.value.node_provisioning_profile]
    content {
      default_node_pools = try(node_provisioning_profile.value.default_node_pools, null) != null ? node_provisioning_profile.value.default_node_pools : "None"
      mode               = try(node_provisioning_profile.value.mode, null) != null ? node_provisioning_profile.value.mode : "Manual"
    }
  }

  dynamic "ingress_application_gateway" {
    for_each = each.value.ingress_application_gateway == null ? [] : [each.value.ingress_application_gateway]
    content {
      gateway_id   = ingress_application_gateway.value.gateway_id
      gateway_name = ingress_application_gateway.value.gateway_name
      subnet_cidr  = ingress_application_gateway.value.subnet_cidr
      subnet_id    = ingress_application_gateway.value.subnet_id
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = !each.value.oms_agent_enabled || (each.value.log_analytics_workspace_key != null && contains(keys(var.log_analytics_workspaces), each.value.log_analytics_workspace_key))
      error_message = "oms_agent_enabled requires a valid log_analytics_workspace_key."
    }
    precondition {
      condition     = !each.value.default_node_pool.auto_scaling_enabled || (each.value.default_node_pool.min_count != null && each.value.default_node_pool.max_count != null && each.value.default_node_pool.max_count >= each.value.default_node_pool.min_count)
      error_message = "default_node_pool autoscaling requires min_count <= max_count."
    }
    precondition {
      condition     = each.value.service_mesh == null || contains(["Istio"], each.value.service_mesh.mode)
      error_message = "service_mesh mode must be Istio."
    }
    precondition {
      condition     = each.value.ingress_application_gateway == null || ((try(each.value.ingress_application_gateway.gateway_id, null) != null) != (try(each.value.ingress_application_gateway.gateway_name, null) != null))
      error_message = "ingress_application_gateway must set exactly one of gateway_id or gateway_name."
    }
  }
}

resource "azurerm_kubernetes_cluster_node_pool" "this" {
  for_each = var.node_pools

  name                  = each.value.name
  kubernetes_cluster_id = azurerm_kubernetes_cluster.this[each.value.cluster_key].id
  vm_size               = each.value.vm_size
  mode                  = each.value.mode
  node_count            = each.value.auto_scaling_enabled ? null : each.value.node_count
  auto_scaling_enabled  = each.value.auto_scaling_enabled
  min_count             = each.value.auto_scaling_enabled ? each.value.min_count : null
  max_count             = each.value.auto_scaling_enabled ? each.value.max_count : null
  vnet_subnet_id        = each.value.vnet_subnet_id
  os_disk_size_gb       = each.value.os_disk_size_gb
  os_disk_type          = each.value.os_disk_type
  os_type               = each.value.os_type
  priority              = each.value.priority
  zones                 = length(each.value.zones) > 0 ? each.value.zones : null
  node_labels           = each.value.node_labels
  node_taints           = each.value.node_taints
  max_pods              = each.value.max_pods

  lifecycle {
    precondition {
      condition     = contains(keys(var.kubernetes_clusters), each.value.cluster_key)
      error_message = "cluster_key '${each.value.cluster_key}' does not exist."
    }
    precondition {
      condition     = !each.value.auto_scaling_enabled || (each.value.min_count != null && each.value.max_count != null && each.value.max_count >= each.value.min_count)
      error_message = "node pool autoscaling requires min_count <= max_count."
    }
    precondition {
      condition     = contains(["User", "System"], each.value.mode)
      error_message = "node pool mode must be User or System."
    }
  }
}
