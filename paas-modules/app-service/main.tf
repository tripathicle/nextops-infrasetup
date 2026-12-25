# Reusable App Service module: plans plus Linux/Windows Web Apps.
# All apps enforce HTTPS-only and avoid public management exposure.

resource "azurerm_service_plan" "this" {
  for_each = var.service_plans

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  os_type             = each.value.os_type
  sku_name            = each.value.sku_name

  per_site_scaling_enabled = each.value.per_site_scaling_enabled
  zone_balancing_enabled   = each.value.zone_balancing_enabled
  worker_count             = each.value.worker_count

  tags = merge(var.common_tags, each.value.tags)

  lifecycle {
    precondition {
      condition     = contains(["Linux", "Windows"], each.value.os_type)
      error_message = "service plan os_type must be Linux or Windows."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = each.value.worker_count == null || each.value.worker_count >= 1
      error_message = "worker_count must be at least 1 when set."
    }
  }
}

resource "azurerm_linux_web_app" "this" {
  for_each = var.linux_web_apps

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  service_plan_id               = azurerm_service_plan.this[each.value.service_plan_key].id
  https_only                    = each.value.https_only
  public_network_access_enabled = each.value.public_network_access_enabled
  virtual_network_subnet_id     = each.value.virtual_network_subnet_id
  app_settings                  = each.value.app_settings

  site_config {
    always_on              = each.value.site_config.always_on
    minimum_tls_version    = each.value.site_config.minimum_tls_version
    ftps_state             = each.value.site_config.ftps_state
    http2_enabled          = each.value.site_config.http2_enabled
    health_check_path      = each.value.site_config.health_check_path
    worker_count           = each.value.site_config.worker_count
    vnet_route_all_enabled = each.value.site_config.vnet_route_all_enabled

    dynamic "application_stack" {
      for_each = each.value.site_config.application_stack == null ? [] : [each.value.site_config.application_stack]
      content {
        dotnet_version           = application_stack.value.dotnet_version
        node_version             = application_stack.value.node_version
        python_version           = application_stack.value.python_version
        php_version              = application_stack.value.php_version
        java_version             = application_stack.value.java_version
        java_server              = application_stack.value.java_server
        java_server_version      = application_stack.value.java_server_version
        docker_image_name        = application_stack.value.docker_image_name
        docker_registry_url      = application_stack.value.docker_registry_url
        docker_registry_username = application_stack.value.docker_registry_username
        docker_registry_password = application_stack.value.docker_registry_password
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
      condition     = contains(keys(var.service_plans), each.value.service_plan_key)
      error_message = "service_plan_key '${each.value.service_plan_key}' does not exist."
    }
    precondition {
      condition     = var.service_plans[each.value.service_plan_key].os_type == "Linux"
      error_message = "linux_web_apps must reference a Linux service plan."
    }
    precondition {
      condition     = each.value.https_only == true
      error_message = "https_only must be true."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_windows_web_app" "this" {
  for_each = var.windows_web_apps

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  service_plan_id               = azurerm_service_plan.this[each.value.service_plan_key].id
  https_only                    = each.value.https_only
  public_network_access_enabled = each.value.public_network_access_enabled
  virtual_network_subnet_id     = each.value.virtual_network_subnet_id
  app_settings                  = each.value.app_settings

  site_config {
    always_on              = each.value.site_config.always_on
    minimum_tls_version    = each.value.site_config.minimum_tls_version
    ftps_state             = each.value.site_config.ftps_state
    http2_enabled          = each.value.site_config.http2_enabled
    health_check_path      = each.value.site_config.health_check_path
    worker_count           = each.value.site_config.worker_count
    vnet_route_all_enabled = each.value.site_config.vnet_route_all_enabled

    dynamic "application_stack" {
      for_each = each.value.site_config.application_stack == null ? [] : [each.value.site_config.application_stack]
      content {
        current_stack       = application_stack.value.current_stack
        dotnet_version      = application_stack.value.dotnet_version
        dotnet_core_version = application_stack.value.dotnet_core_version
        node_version        = application_stack.value.node_version
        java_version        = application_stack.value.java_version
        python              = application_stack.value.python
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
      condition     = contains(keys(var.service_plans), each.value.service_plan_key)
      error_message = "service_plan_key '${each.value.service_plan_key}' does not exist."
    }
    precondition {
      condition     = var.service_plans[each.value.service_plan_key].os_type == "Windows"
      error_message = "windows_web_apps must reference a Windows service plan."
    }
    precondition {
      condition     = each.value.https_only == true
      error_message = "https_only must be true."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}
