# ============================================================
# PLATFORM TESTS — Edge, Bastion, Key Vault, monitoring,
# backup, private DNS, diagnostics (dev)
# ============================================================

mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "00000000-0000-0000-0000-000000000000"
      client_id       = "00000000-0000-0000-0000-000000000000"
      subscription_id = "00000000-0000-0000-0000-000000000000"
      object_id       = "00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  project_name = "nextops"
  environment  = "dev"
  location     = "swedencentral"
}

# ----------------------------------------------------------
# Positive: platform services configuration
# ----------------------------------------------------------

run "default_bastion_standard_sku" {
  command = plan

  assert {
    condition = alltrue([
      for key, b in var.bastions :
      b.sku == "Standard" && b.scale_units >= 2
    ])
    error_message = "Bastion must use Standard SKU with at least 2 scale units."
  }
}

run "default_agw_waf_enabled" {
  command = plan

  assert {
    condition = alltrue([
      for key, agw in var.application_gateways :
      contains(["WAF_v2", "Standard_v2"], agw.sku_name) &&
      contains(["Detection", "Prevention"], agw.waf_mode)
    ])
    error_message = "Application Gateway must use v2 SKU with valid WAF mode."
  }
}

run "default_private_dns_zones_defined" {
  command = plan

  assert {
    condition = (
      length(var.private_dns_zones) > 0 &&
      alltrue([for k, z in var.private_dns_zones : length(trimspace(z.name)) > 0])
    )
    error_message = "Private DNS zones must be defined."
  }
}

run "default_diagnostic_settings_valid" {
  command = plan

  assert {
    condition = (
      length(var.diagnostic_settings) > 0 &&
      alltrue([
        for key, ds in var.diagnostic_settings :
        contains(["Dedicated", "AzureDiagnostics"], ds.log_analytics_destination_type) &&
        alltrue([
          for l in ds.logs :
          try(l.category, null) != null || try(l.category_group, null) != null
        ])
      ])
    )
    error_message = "Diagnostic settings must target Log Analytics with valid log categories."
  }
}

run "default_monitoring_retention_configured" {
  command = plan

  assert {
    condition = (
      length(trimspace(var.monitoring_log_analytics_workspace_name)) > 0 &&
      var.monitoring_log_analytics_retention_in_days >= 30 &&
      var.monitoring_log_analytics_retention_in_days <= 730 &&
      var.monitoring_application_insights_retention_in_days >= 30
    )
    error_message = "Monitoring workspace and retention must be configured."
  }
}

run "default_backup_vault_configured" {
  command = plan

  assert {
    condition = (
      length(trimspace(var.backup_recovery_services_vault_name)) > 0 &&
      length(trimspace(var.backup_policy_name)) > 0 &&
      length(var.vm_backup_protection) > 0
    )
    error_message = "Backup vault, policy, and VM protection must be configured."
  }
}

# ----------------------------------------------------------
# Negative: invalid platform configuration rejected
# ----------------------------------------------------------

run "empty_bastions_rejected" {
  command = plan

  variables {
    bastions = {}
  }

  expect_failures = [var.bastions]
}

run "empty_firewalls_rejected" {
  command = plan

  variables {
    firewalls = {}
  }

  expect_failures = [var.firewalls]
}

run "empty_firewall_policies_rejected" {
  command = plan

  variables {
    firewall_policies = {}
  }

  expect_failures = [var.firewall_policies]
}

run "empty_agw_rejected" {
  command = plan

  variables {
    application_gateways = {}
  }

  expect_failures = [var.application_gateways]
}

run "agw_invalid_sku_rejected" {
  command = plan

  variables {
    application_gateways = {
      hub_agw = {
        name                           = "nextops-dev-agw-hub"
        resource_group_key             = "hub"
        subnet_key                     = "hub_agw"
        public_ip_key                  = "agw"
        sku_name                       = "Standard_v1"
        sku_tier                       = "Standard"
        zones                          = ["1", "2", "3"]
        gateway_ip_configuration_name  = "agw-hub-gateway-ip"
        frontend_ip_configuration_name = "agw-hub-frontend-ip"
        frontend_port_name             = "agw-hub-frontend-port"
        frontend_port                  = 80
        http_listener_name             = "agw-hub-http-listener"
        backend_pool_name              = "agw-hub-backend-pool"
        backend_ip_addresses           = ["10.10.1.4"]
        backend_http_settings_name     = "agw-hub-backend-http"
        backend_http_settings_port     = 80
        probe_name                     = "agw-hub-backend-probe"
        probe_path                     = "/healthz"
        request_routing_rule_name      = "agw-hub-routing-rule"
        request_routing_rule_priority  = 100
      }
    }
  }

  expect_failures = [var.application_gateways]
}

run "empty_private_dns_zones_rejected" {
  command = plan

  variables {
    private_dns_zones = {}
  }

  expect_failures = [var.private_dns_zones]
}

run "empty_diagnostic_settings_rejected" {
  command = plan

  variables {
    diagnostic_settings = {}
  }

  expect_failures = [var.diagnostic_settings]
}

run "diagnostic_settings_invalid_destination_rejected" {
  command = plan

  variables {
    diagnostic_settings = {
      firewall_diagnostics = {
        name                           = "nextops-dev-fw-diagnostics"
        target_resource_id             = null
        log_analytics_destination_type = "InvalidDestination"
        metrics                        = [{ category = "AllMetrics" }]
        logs                           = [{ category = "AzureFirewallApplicationRule" }]
      }
    }
  }

  expect_failures = [var.diagnostic_settings]
}
