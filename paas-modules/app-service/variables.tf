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
}

variable "linux_web_apps" {
  description = "Map of Linux Web App key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    service_plan_key              = string
    https_only                    = optional(bool, true)
    public_network_access_enabled = optional(bool, false)
    virtual_network_subnet_id     = optional(string, null)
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
  description = "Map of Windows Web App key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    service_plan_key              = string
    https_only                    = optional(bool, true)
    public_network_access_enabled = optional(bool, false)
    virtual_network_subnet_id     = optional(string, null)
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

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}
