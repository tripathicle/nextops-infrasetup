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

  # Resolve logical subnet/DNS keys to Azure resource IDs.
  linux_web_apps = {
    for key, app in var.linux_web_apps : key => merge(app, {
      virtual_network_subnet_id = app.virtual_network_subnet_key == null ? null : module.subnet.subnets[app.virtual_network_subnet_key].id
    })
  }

  windows_web_apps = {
    for key, app in var.windows_web_apps : key => merge(app, {
      virtual_network_subnet_id = app.virtual_network_subnet_key == null ? null : module.subnet.subnets[app.virtual_network_subnet_key].id
    })
  }

  linux_function_apps = {
    for key, app in var.linux_function_apps : key => merge(app, {
      virtual_network_subnet_id = app.virtual_network_subnet_key == null ? null : module.subnet.subnets[app.virtual_network_subnet_key].id
    })
  }

  windows_function_apps = {
    for key, app in var.windows_function_apps : key => merge(app, {
      virtual_network_subnet_id = app.virtual_network_subnet_key == null ? null : module.subnet.subnets[app.virtual_network_subnet_key].id
    })
  }

  container_app_environments = {
    for key, env in var.container_app_environments : key => merge(env, {
      log_analytics_workspace_id = env.use_central_log_analytics ? module.monitoring.monitoring.log_analytics_workspace.id : null
      infrastructure_subnet_id   = env.infrastructure_subnet_key == null ? null : module.subnet.subnets[env.infrastructure_subnet_key].id
    })
  }

  postgresql_flexible_servers = {
    for key, server in var.postgresql_flexible_servers : key => merge(server, {
      delegated_subnet_id = server.delegated_subnet_key == null ? null : module.subnet.subnets[server.delegated_subnet_key].id
      private_dns_zone_id = server.private_dns_zone_key == null ? null : module.private_dns.private_dns_zones[server.private_dns_zone_key].id
    })
  }

  mysql_flexible_servers = {
    for key, server in var.mysql_flexible_servers : key => merge(server, {
      delegated_subnet_id = server.delegated_subnet_key == null ? null : module.subnet.subnets[server.delegated_subnet_key].id
      private_dns_zone_id = server.private_dns_zone_key == null ? null : module.private_dns.private_dns_zones[server.private_dns_zone_key].id
    })
  }

  # Service resource IDs indexed as "<target_type>:<target_key>" for private endpoints.
  private_link_targets = merge(
    { for k, v in module.key_vault.key_vaults : "key_vault:${k}" => v.id },
    { for k, v in module.storage_account.storage_accounts : "storage_account:${k}" => v.id },
    { for k, v in module.app_service.linux_web_apps : "app_service:${k}" => v.id },
    { for k, v in module.app_service.windows_web_apps : "app_service:${k}" => v.id },
    { for k, v in module.function_app.linux_function_apps : "function_app:${k}" => v.id },
    { for k, v in module.function_app.windows_function_apps : "function_app:${k}" => v.id },
    { for k, v in module.azure_sql.mssql_servers : "mssql:${k}" => v.id },
    { for k, v in module.postgresql.postgresql_flexible_servers : "postgresql:${k}" => v.id },
    { for k, v in module.mysql.mysql_flexible_servers : "mysql:${k}" => v.id },
    { for k, v in module.cosmos_db.cosmosdb_accounts : "cosmosdb:${k}" => v.id },
    { for k, v in module.redis.managed_redis_instances : "redis:${k}" => v.id },
    { for k, v in module.service_bus.servicebus_namespaces : "service_bus:${k}" => v.id },
    { for k, v in module.event_hubs.eventhub_namespaces : "event_hubs:${k}" => v.id },
    { for k, v in module.event_grid.eventgrid_topics : "event_grid:${k}" => v.id },
    { for k, v in module.app_configuration.app_configuration_stores : "app_configuration:${k}" => v.id },
    { for k, v in module.api_management.api_management_services : "api_management:${k}" => v.id }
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

  mssql_failover_groups = {
    for key, req in var.mssql_failover_group_requests : key => {
      name                 = req.name
      server_id            = module.azure_sql.mssql_servers[req.server_key].id
      partner_server_id    = module.azure_sql.mssql_servers[req.partner_server_key].id
      failover_policy_mode = req.failover_policy_mode
      grace_minutes        = req.grace_minutes
    }
  }
}
