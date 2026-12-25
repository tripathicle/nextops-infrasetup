locals {
  common_tags = merge(var.common_tags, {
    managed_by = "terraform"
  })

  primary_vnet_key = keys(var.vnets)[0]

  zone_key_by_name = {
    for key, zone in var.private_dns_zones : zone.name => key
  }

  private_dns_zone_vnet_links = {
    for key, zone in var.private_dns_zones : key => {
      dns_zone_key         = key
      vnet_id              = module.vnet.vnets[local.primary_vnet_key].id
      registration_enabled = false
    }
  }

  kubernetes_clusters = {
    for key, cluster in var.kubernetes_clusters : key => merge(cluster, {
      default_node_pool = merge(cluster.default_node_pool, {
        vnet_subnet_id = module.subnet.subnets[cluster.default_node_pool.subnet_key].id
      })
    })
  }

  node_pools = {
    for key, pool in var.node_pools : key => merge(pool, {
      vnet_subnet_id = module.subnet.subnets[pool.subnet_key].id
    })
  }

  container_registries = var.container_registries

  federated_identity_credentials = {
    for key, req in var.federated_identity_credential_requests : key => {
      name         = req.name
      identity_key = req.identity_key
      issuer_url   = module.aks.kubernetes_clusters[req.cluster_key].oidc_issuer_url
      subject      = req.subject
      audience     = req.audience
    }
  }

  application_gateways = {
    for key, gw in var.application_gateways : key => merge(gw, {
      gateway_ip_configuration = merge(gw.gateway_ip_configuration, {
        subnet_id = module.subnet.subnets[gw.gateway_ip_configuration.subnet_key].id
      })
      frontend_ip_configuration = merge(gw.frontend_ip_configuration, {
        public_ip_address_id = gw.frontend_ip_configuration.public_ip_key == null ? null : module.public_ip[0].public_ips[gw.frontend_ip_configuration.public_ip_key].id
        subnet_id            = gw.frontend_ip_configuration.subnet_key == null ? null : module.subnet.subnets[gw.frontend_ip_configuration.subnet_key].id
      })
    })
  }

  private_link_targets = merge(
    { for k, v in module.key_vault.key_vaults : "key_vault:${k}" => v.id },
    { for k, v in module.acr.container_registries : "acr:${k}" => v.id }
  )

  private_endpoints = {
    for key, req in var.private_endpoint_requests : key => {
      name                           = req.name
      resource_group_key             = req.resource_group_key
      subnet_id                      = module.subnet.subnets[req.subnet_key].id
      private_connection_resource_id = local.private_link_targets["${req.target_type}:${req.target_key}"]
      subresource_names              = req.subresource_names
      is_manual_connection           = false
      private_dns_zone_ids = [
        for zone_name in req.dns_zone_names :
        module.private_dns.private_dns_zones[local.zone_key_by_name[zone_name]].id
      ]
    }
  }

  kubernetes_backups = {
    for key, req in var.kubernetes_backup_requests : key => merge(req, {
      kubernetes_cluster_id = module.aks.kubernetes_clusters[req.cluster_key].id
    })
  }

  # Monitoring scopes restricted to resources that do not depend on module.monitoring
  # (AKS depends on the Log Analytics workspace, so alerting on AKS is done via Container Insights).
  monitoring_scope_ids = merge(
    { for k, v in module.acr.container_registries : "acr:${k}" => v.id },
    { for k, v in module.key_vault.key_vaults : "key_vault:${k}" => v.id },
    { for k, v in module.resource_group.resource_groups : "resource_group:${k}" => v.id }
  )

  metric_alerts = {
    for key, alert in var.metric_alerts : key => merge(alert, {
      scopes = [
        for scope in alert.scopes :
        can(regex("^/subscriptions/", scope)) ? scope : local.monitoring_scope_ids[scope]
      ]
    })
  }

  diagnostic_settings = {
    for key, ds in var.diagnostic_settings : key => merge(ds, {
      target_resource_id = can(regex("^/subscriptions/", ds.target_resource_id)) ? ds.target_resource_id : local.monitoring_scope_ids[ds.target_resource_id]
    })
  }

  # Resolve role assignment requests to concrete scopes and principals after modules exist.
  role_scope_ids = merge(
    { for k, v in module.resource_group.resource_groups : "resource_group:${k}" => v.id },
    { for k, v in module.key_vault.key_vaults : "key_vault:${k}" => v.id },
    { for k, v in module.aks.kubernetes_clusters : "aks:${k}" => v.id },
    { for k, v in module.acr.container_registries : "acr:${k}" => v.id }
  )

  role_principal_ids = merge(
    { for k, v in module.workload_identity.managed_identities : "identity:${k}" => v.principal_id },
    { for k, v in module.aks.kubernetes_clusters : "aks:${k}" => v.principal_id },
    { for k, v in module.aks.kubernetes_clusters : "aks_agent:${k}" => v.kubelet_identity_object_id },
    { for k, v in module.acr.container_registries : "acr:${k}" => v.principal_id }
  )

  role_assignments = {
    for key, req in var.role_assignment_requests : key => {
      scope                            = local.role_scope_ids["${req.scope_type}:${req.scope_key}"]
      role_definition_name             = req.role_definition_name
      principal_id                     = local.role_principal_ids["${req.principal_source}:${req.principal_key}"]
      skip_service_principal_aad_check = false
    }
  }
}
