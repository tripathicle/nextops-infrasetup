variable "function_plans" {
  description = "Map of Function App Service Plan key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    os_type            = string
    sku_name           = string
    worker_count       = optional(number, null)
    tags               = optional(map(string), {})
  }))
  default = {}
}

variable "linux_function_apps" {
  description = "Map of Linux Function App key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    service_plan_key              = string
    storage_account_name          = optional(string, null)
    storage_account_access_key    = optional(string, null)
    storage_uses_managed_identity = optional(bool, true)
    https_only                    = optional(bool, true)
    public_network_access_enabled = optional(bool, false)
    virtual_network_subnet_id     = optional(string, null)
    app_settings                  = optional(map(string), {})
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    site_config = optional(object({
      always_on                        = optional(bool, true)
      minimum_tls_version              = optional(string, "1.2")
      ftps_state                       = optional(string, "Disabled")
      http2_enabled                    = optional(bool, false)
      health_check_path                = optional(string, null)
      app_scale_limit                  = optional(number, null)
      elastic_instance_minimum         = optional(number, null)
      runtime_scale_monitoring_enabled = optional(bool, false)
      application_stack = optional(object({
        dotnet_version              = optional(string, null)
        node_version                = optional(string, null)
        python_version              = optional(string, null)
        java_version                = optional(string, null)
        powershell_core_version     = optional(string, null)
        use_custom_runtime          = optional(bool, null)
        use_dotnet_isolated_runtime = optional(bool, null)
      }), null)
    }), {})
  }))
  default = {}
}

variable "windows_function_apps" {
  description = "Map of Windows Function App key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    service_plan_key              = string
    storage_account_name          = optional(string, null)
    storage_account_access_key    = optional(string, null)
    storage_uses_managed_identity = optional(bool, true)
    https_only                    = optional(bool, true)
    public_network_access_enabled = optional(bool, false)
    virtual_network_subnet_id     = optional(string, null)
    app_settings                  = optional(map(string), {})
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
    site_config = optional(object({
      always_on                        = optional(bool, true)
      minimum_tls_version              = optional(string, "1.2")
      ftps_state                       = optional(string, "Disabled")
      http2_enabled                    = optional(bool, false)
      health_check_path                = optional(string, null)
      app_scale_limit                  = optional(number, null)
      elastic_instance_minimum         = optional(number, null)
      runtime_scale_monitoring_enabled = optional(bool, false)
      application_stack = optional(object({
        dotnet_version          = optional(string, null)
        node_version            = optional(string, null)
        java_version            = optional(string, null)
        powershell_core_version = optional(string, null)
        use_custom_runtime      = optional(bool, null)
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
