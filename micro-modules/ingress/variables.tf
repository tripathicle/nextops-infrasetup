variable "application_gateways" {
  description = "Map of Application Gateway key -> configuration (L7 ingress with optional WAF v2)."
  type = map(object({
    name               = string
    resource_group_key = string
    sku_name           = optional(string, "WAF_v2")
    sku_tier           = optional(string, "WAF_v2")
    autoscale = optional(object({
      min_capacity = number
      max_capacity = number
    }), { min_capacity = 1, max_capacity = 3 })
    zones              = optional(list(string), [])
    firewall_policy_id = optional(string, null)
    waf_configuration = optional(object({
      enabled                  = optional(bool, true)
      firewall_mode            = optional(string, "Prevention")
      rule_set_type            = optional(string, "OWASP")
      rule_set_version         = string
      file_upload_limit_mb     = optional(number, 100)
      max_request_body_size_kb = optional(number, 128)
      request_body_check       = optional(bool, true)
    }), null)
    gateway_ip_configuration = object({
      name      = string
      subnet_id = string
    })
    frontend_ip_configuration = object({
      name                          = string
      public_ip_address_id          = optional(string, null)
      private_ip_address            = optional(string, null)
      private_ip_address_allocation = optional(string, "Dynamic")
      subnet_id                     = optional(string, null)
    })
    frontend_ports = list(object({
      name = string
      port = number
    }))
    backend_address_pools = list(object({
      name         = string
      fqdns        = optional(list(string), [])
      ip_addresses = optional(list(string), [])
    }))
    backend_http_settings = list(object({
      name                  = string
      port                  = number
      protocol              = string
      cookie_based_affinity = optional(string, "Disabled")
      request_timeout       = optional(number, 20)
      host_name             = optional(string, null)
    }))
    http_listeners = list(object({
      name                           = string
      frontend_ip_configuration_name = string
      frontend_port_name             = string
      protocol                       = string
      host_name                      = optional(string, null)
      ssl_certificate_name           = optional(string, null)
      firewall_policy_id             = optional(string, null)
    }))
    ssl_certificates = optional(list(object({
      name                = string
      key_vault_secret_id = string
    })), [])
    request_routing_rules = list(object({
      name                       = string
      rule_type                  = optional(string, "Basic")
      priority                   = number
      http_listener_name         = string
      backend_address_pool_name  = optional(string, null)
      backend_http_settings_name = optional(string, null)
    }))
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

