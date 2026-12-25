# Reusable Function App module for Linux and Windows hosting plans.
# Storage access uses managed identity by default; connection strings/keys
# are only accepted through sensitive variables and are never hardcoded.

resource "azurerm_service_plan" "this" {
  for_each = var.function_plans

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  os_type             = each.value.os_type
  sku_name            = each.value.sku_name
  worker_count        = each.value.worker_count
  tags                = merge(var.common_tags, each.value.tags)

  lifecycle {
    precondition {
      condition     = contains(["Linux", "Windows"], each.value.os_type)
      error_message = "function plan os_type must be Linux or Windows."
    }
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_linux_function_app" "this" {
  for_each = var.linux_function_apps

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  service_plan_id               = azurerm_service_plan.this[each.value.service_plan_key].id
  storage_account_name          = each.value.storage_account_name
  storage_account_access_key    = each.value.storage_uses_managed_identity ? null : each.value.storage_account_access_key
  storage_uses_managed_identity = each.value.storage_uses_managed_identity
  https_only                    = each.value.https_only
  public_network_access_enabled = each.value.public_network_access_enabled
  virtual_network_subnet_id     = each.value.virtual_network_subnet_id
  app_settings                  = each.value.app_settings

  site_config {
    always_on                        = each.value.site_config.always_on
    minimum_tls_version              = each.value.site_config.minimum_tls_version
    ftps_state                       = each.value.site_config.ftps_state
    http2_enabled                    = each.value.site_config.http2_enabled
    health_check_path                = each.value.site_config.health_check_path
    app_scale_limit                  = each.value.site_config.app_scale_limit
    elastic_instance_minimum         = each.value.site_config.elastic_instance_minimum
    runtime_scale_monitoring_enabled = each.value.site_config.runtime_scale_monitoring_enabled

    dynamic "application_stack" {
      for_each = each.value.site_config.application_stack == null ? [] : [each.value.site_config.application_stack]
      content {
        dotnet_version              = application_stack.value.dotnet_version
        node_version                = application_stack.value.node_version
        python_version              = application_stack.value.python_version
        java_version                = application_stack.value.java_version
        powershell_core_version     = application_stack.value.powershell_core_version
        use_custom_runtime          = application_stack.value.use_custom_runtime
        use_dotnet_isolated_runtime = application_stack.value.use_dotnet_isolated_runtime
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
      condition     = contains(keys(var.function_plans), each.value.service_plan_key)
      error_message = "service_plan_key '${each.value.service_plan_key}' does not exist."
    }
    precondition {
      condition     = var.function_plans[each.value.service_plan_key].os_type == "Linux"
      error_message = "linux_function_apps must reference a Linux function plan."
    }
    precondition {
      condition     = each.value.storage_uses_managed_identity || (each.value.storage_account_name != null && each.value.storage_account_access_key != null)
      error_message = "Provide storage_account_name and storage_account_access_key when not using managed identity."
    }
    precondition {
      condition     = each.value.https_only == true
      error_message = "https_only must be true."
    }
  }
}

resource "azurerm_windows_function_app" "this" {
  for_each = var.windows_function_apps

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  service_plan_id               = azurerm_service_plan.this[each.value.service_plan_key].id
  storage_account_name          = each.value.storage_account_name
  storage_account_access_key    = each.value.storage_uses_managed_identity ? null : each.value.storage_account_access_key
  storage_uses_managed_identity = each.value.storage_uses_managed_identity
  https_only                    = each.value.https_only
  public_network_access_enabled = each.value.public_network_access_enabled
  virtual_network_subnet_id     = each.value.virtual_network_subnet_id
  app_settings                  = each.value.app_settings

  site_config {
    always_on                        = each.value.site_config.always_on
    minimum_tls_version              = each.value.site_config.minimum_tls_version
    ftps_state                       = each.value.site_config.ftps_state
    http2_enabled                    = each.value.site_config.http2_enabled
    health_check_path                = each.value.site_config.health_check_path
    app_scale_limit                  = each.value.site_config.app_scale_limit
    elastic_instance_minimum         = each.value.site_config.elastic_instance_minimum
    runtime_scale_monitoring_enabled = each.value.site_config.runtime_scale_monitoring_enabled

    dynamic "application_stack" {
      for_each = each.value.site_config.application_stack == null ? [] : [each.value.site_config.application_stack]
      content {
        dotnet_version          = application_stack.value.dotnet_version
        node_version            = application_stack.value.node_version
        java_version            = application_stack.value.java_version
        powershell_core_version = application_stack.value.powershell_core_version
        use_custom_runtime      = application_stack.value.use_custom_runtime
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
      condition     = contains(keys(var.function_plans), each.value.service_plan_key)
      error_message = "service_plan_key '${each.value.service_plan_key}' does not exist."
    }
    precondition {
      condition     = var.function_plans[each.value.service_plan_key].os_type == "Windows"
      error_message = "windows_function_apps must reference a Windows function plan."
    }
    precondition {
      condition     = each.value.storage_uses_managed_identity || (each.value.storage_account_name != null && each.value.storage_account_access_key != null)
      error_message = "Provide storage_account_name and storage_account_access_key when not using managed identity."
    }
    precondition {
      condition     = each.value.https_only == true
      error_message = "https_only must be true."
    }
  }
}
