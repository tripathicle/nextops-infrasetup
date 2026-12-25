variable "container_app_environments" {
  description = "Map of Container App Environment key -> configuration."
  type = map(object({
    name                           = string
    resource_group_key             = string
    log_analytics_workspace_id     = optional(string, null)
    infrastructure_subnet_id       = optional(string, null)
    internal_load_balancer_enabled = optional(bool, false)
    zone_redundancy_enabled        = optional(bool, false)
    public_network_access          = optional(string, "Disabled")
    workload_profiles = optional(list(object({
      name                  = string
      workload_profile_type = string
      minimum_count         = optional(number, null)
      maximum_count         = optional(number, null)
    })), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}
}

variable "container_apps" {
  description = "Map of Container App key -> configuration."
  type = map(object({
    name                  = string
    resource_group_key    = string
    environment_key       = string
    revision_mode         = optional(string, "Single")
    workload_profile_name = optional(string, null)
    min_replicas          = optional(number, 0)
    max_replicas          = optional(number, 1)
    containers = list(object({
      name    = string
      image   = string
      cpu     = number
      memory  = string
      command = optional(list(string), [])
      args    = optional(list(string), [])
      env = optional(list(object({
        name        = string
        value       = optional(string, null)
        secret_name = optional(string, null)
      })), [])
    }))
    ingress = optional(object({
      external_enabled           = optional(bool, false)
      target_port                = number
      transport                  = optional(string, "auto")
      allow_insecure_connections = optional(bool, false)
      traffic_weight = optional(list(object({
        percentage      = number
        latest_revision = optional(bool, true)
        label           = optional(string, null)
        revision_suffix = optional(string, null)
      })), [])
    }), null)
    secrets = optional(list(object({
      name                = string
      value               = optional(string, null)
      key_vault_secret_id = optional(string, null)
      identity            = optional(string, null)
    })), [])
    registries = optional(list(object({
      server               = string
      username             = optional(string, null)
      password_secret_name = optional(string, null)
      identity             = optional(string, null)
    })), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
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
