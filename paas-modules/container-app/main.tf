# Reusable Azure Container Apps module (environment + apps).
# Supports managed identity, private ingress defaults, Key Vault secret refs,
# optional workload profiles and scale bounds.

resource "azurerm_container_app_environment" "this" {
  for_each = var.container_app_environments

  name                           = each.value.name
  resource_group_name            = var.resource_groups[each.value.resource_group_key].name
  location                       = var.resource_groups[each.value.resource_group_key].location
  log_analytics_workspace_id     = each.value.log_analytics_workspace_id
  infrastructure_subnet_id       = each.value.infrastructure_subnet_id
  internal_load_balancer_enabled = each.value.internal_load_balancer_enabled
  zone_redundancy_enabled        = each.value.zone_redundancy_enabled
  public_network_access          = each.value.public_network_access

  dynamic "workload_profile" {
    for_each = each.value.workload_profiles
    content {
      name                  = workload_profile.value.name
      workload_profile_type = workload_profile.value.workload_profile_type
      minimum_count         = workload_profile.value.minimum_count
      maximum_count         = workload_profile.value.maximum_count
    }
  }

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.type == "UserAssigned" ? identity.value.identity_ids : null
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = contains(["Enabled", "Disabled"], each.value.public_network_access)
      error_message = "public_network_access must be Enabled or Disabled."
    }
    precondition {
      condition     = !each.value.internal_load_balancer_enabled || (each.value.infrastructure_subnet_id != null)
      error_message = "infrastructure_subnet_id is required for internal load balancer environments."
    }
  }
}

resource "azurerm_container_app" "this" {
  for_each = var.container_apps

  name                         = each.value.name
  resource_group_name          = var.resource_groups[each.value.resource_group_key].name
  container_app_environment_id = azurerm_container_app_environment.this[each.value.environment_key].id
  revision_mode                = each.value.revision_mode
  workload_profile_name        = each.value.workload_profile_name

  dynamic "secret" {
    for_each = each.value.secrets
    content {
      name                = secret.value.name
      value               = secret.value.value
      key_vault_secret_id = secret.value.key_vault_secret_id
      identity            = secret.value.identity
    }
  }

  dynamic "registry" {
    for_each = each.value.registries
    content {
      server               = registry.value.server
      username             = registry.value.username
      password_secret_name = registry.value.password_secret_name
      identity             = registry.value.identity
    }
  }

  dynamic "ingress" {
    for_each = each.value.ingress == null ? [] : [each.value.ingress]
    content {
      external_enabled           = ingress.value.external_enabled
      target_port                = ingress.value.target_port
      transport                  = ingress.value.transport
      allow_insecure_connections = ingress.value.allow_insecure_connections

      dynamic "traffic_weight" {
        for_each = length(ingress.value.traffic_weight) > 0 ? ingress.value.traffic_weight : [{
          percentage      = 100
          latest_revision = true
          label           = null
          revision_suffix = null
        }]
        content {
          percentage      = traffic_weight.value.percentage
          latest_revision = traffic_weight.value.latest_revision
          label           = traffic_weight.value.label
          revision_suffix = traffic_weight.value.revision_suffix
        }
      }
    }
  }

  template {
    min_replicas = each.value.min_replicas
    max_replicas = each.value.max_replicas

    dynamic "container" {
      for_each = each.value.containers
      content {
        name    = container.value.name
        image   = container.value.image
        cpu     = container.value.cpu
        memory  = container.value.memory
        command = container.value.command
        args    = container.value.args

        dynamic "env" {
          for_each = container.value.env
          content {
            name        = env.value.name
            value       = env.value.value
            secret_name = env.value.secret_name
          }
        }
      }
    }
  }

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.type == "UserAssigned" ? identity.value.identity_ids : null
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.container_app_environments), each.value.environment_key)
      error_message = "environment_key '${each.value.environment_key}' does not exist."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = each.value.max_replicas >= each.value.min_replicas && each.value.min_replicas >= 0
      error_message = "Container App replica bounds must satisfy 0 <= min_replicas <= max_replicas."
    }
    precondition {
      condition     = length(each.value.containers) > 0
      error_message = "At least one container is required."
    }
  }
}
