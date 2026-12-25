# Reusable L7 ingress module: Application Gateway v2 with optional WAF v2,
# private frontend support, Key Vault certificates and autoscaling.
# Used for AKS ingress (AGIC or direct backend pools) in front of microservices.
# Azure Application Gateway for Containers is not available in azurerm 5.16.

resource "azurerm_application_gateway" "this" {
  for_each = var.application_gateways

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  zones               = length(each.value.zones) > 0 ? each.value.zones : null
  firewall_policy_id  = each.value.firewall_policy_id

  sku {
    name     = each.value.sku_name
    tier     = each.value.sku_tier
    capacity = null
  }

  autoscale_configuration {
    min_capacity = each.value.autoscale.min_capacity
    max_capacity = each.value.autoscale.max_capacity
  }

  gateway_ip_configuration {
    name      = each.value.gateway_ip_configuration.name
    subnet_id = each.value.gateway_ip_configuration.subnet_id
  }

  frontend_ip_configuration {
    name                          = each.value.frontend_ip_configuration.name
    public_ip_address_id          = each.value.frontend_ip_configuration.public_ip_address_id
    private_ip_address            = each.value.frontend_ip_configuration.private_ip_address
    private_ip_address_allocation = each.value.frontend_ip_configuration.private_ip_address_allocation
  }

  dynamic "frontend_port" {
    for_each = each.value.frontend_ports
    content {
      name = frontend_port.value.name
      port = frontend_port.value.port
    }
  }

  dynamic "backend_address_pool" {
    for_each = each.value.backend_address_pools
    content {
      name         = backend_address_pool.value.name
      fqdns        = backend_address_pool.value.fqdns
      ip_addresses = backend_address_pool.value.ip_addresses
    }
  }

  dynamic "backend_http_settings" {
    for_each = each.value.backend_http_settings
    content {
      name                  = backend_http_settings.value.name
      port                  = backend_http_settings.value.port
      protocol              = backend_http_settings.value.protocol
      cookie_based_affinity = backend_http_settings.value.cookie_based_affinity
      request_timeout       = backend_http_settings.value.request_timeout
      host_name             = backend_http_settings.value.host_name
    }
  }

  dynamic "http_listener" {
    for_each = each.value.http_listeners
    content {
      name                           = http_listener.value.name
      frontend_ip_configuration_name = http_listener.value.frontend_ip_configuration_name
      frontend_port_name             = http_listener.value.frontend_port_name
      protocol                       = http_listener.value.protocol
      host_name                      = http_listener.value.host_name
      ssl_certificate_name           = http_listener.value.ssl_certificate_name
      firewall_policy_id             = http_listener.value.firewall_policy_id
    }
  }

  dynamic "ssl_certificate" {
    for_each = each.value.ssl_certificates
    content {
      name                = ssl_certificate.value.name
      key_vault_secret_id = ssl_certificate.value.key_vault_secret_id
    }
  }

  dynamic "request_routing_rule" {
    for_each = each.value.request_routing_rules
    content {
      name                       = request_routing_rule.value.name
      rule_type                  = request_routing_rule.value.rule_type
      priority                   = request_routing_rule.value.priority
      http_listener_name         = request_routing_rule.value.http_listener_name
      backend_address_pool_name  = request_routing_rule.value.backend_address_pool_name
      backend_http_settings_name = request_routing_rule.value.backend_http_settings_name
    }
  }

  dynamic "waf_configuration" {
    for_each = each.value.waf_configuration == null ? [] : [each.value.waf_configuration]
    content {
      enabled                  = waf_configuration.value.enabled
      firewall_mode            = waf_configuration.value.firewall_mode
      rule_set_type            = waf_configuration.value.rule_set_type
      rule_set_version         = waf_configuration.value.rule_set_version
      file_upload_limit_mb     = waf_configuration.value.file_upload_limit_mb
      max_request_body_size_kb = waf_configuration.value.max_request_body_size_kb
      request_body_check       = waf_configuration.value.request_body_check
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
      condition     = contains(["Standard_v2", "WAF_v2"], each.value.sku_tier)
      error_message = "Application Gateway v2 tier must be Standard_v2 or WAF_v2."
    }
    precondition {
      condition     = each.value.autoscale.max_capacity >= each.value.autoscale.min_capacity
      error_message = "autoscale max_capacity must be >= min_capacity."
    }
    precondition {
      condition     = each.value.frontend_ip_configuration.public_ip_address_id != null || (each.value.frontend_ip_configuration.private_ip_address != null && each.value.frontend_ip_configuration.subnet_id != null)
      error_message = "frontend_ip_configuration requires public_ip_address_id or private_ip_address with subnet_id."
    }
  }
}

