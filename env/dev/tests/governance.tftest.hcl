# ============================================================
# GOVERNANCE TESTS — Tags, environment baseline, safety (dev)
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

run "default_environment_values" {
  command = plan

  assert {
    condition     = var.project_name == "nextops" && var.environment == "dev"
    error_message = "Dev environment must use project_name nextops and environment dev."
  }
}

run "default_common_tags_required_keys" {
  command = plan

  assert {
    condition = alltrue([
      for key in ["Environment", "Owner", "CostCenter", "Application", "ManagedBy"] :
      contains(keys(var.common_tags), key) && length(trimspace(var.common_tags[key])) > 0
    ])
    error_message = "common_tags must define all required governance tags."
  }
}

run "merged_tags_include_project_environment_managed_by" {
  command = plan

  assert {
    condition = (
      merge(var.common_tags, {
        project     = var.project_name
        environment = var.environment
        managed_by  = "terraform"
      })["environment"] == var.environment &&
      merge(var.common_tags, {
        project     = var.project_name
        environment = var.environment
        managed_by  = "terraform"
      })["project"] == var.project_name
    )
    error_message = "Merged tags must include project and environment."
  }
}

run "dev_prevent_destroy_disabled_for_teardown" {
  command = plan

  assert {
    condition     = var.prevent_destroy == false
    error_message = "dev intentionally allows teardown; prevent_destroy should be false in dev."
  }
}

run "default_firewall_diagnostics_present" {
  command = plan

  assert {
    condition = (
      contains(keys(var.diagnostic_settings), "firewall_diagnostics") &&
      var.diagnostic_settings["firewall_diagnostics"].log_analytics_destination_type == "Dedicated"
    )
    error_message = "Firewall diagnostic settings must be present and validated before apply."
  }
}

run "default_resources_live_in_swedencentral" {
  command = plan

  assert {
    condition = alltrue([
      for key, rg in var.resource_groups : rg.location == "swedencentral"
    ])
    error_message = "All dev resource groups must be in swedencentral."
  }
}

run "environment_production_rejected_in_dev" {
  command = plan

  variables {
    environment = "production"
  }

  expect_failures = [var.environment]
}

run "empty_vnets_rejected" {
  command = plan

  variables {
    vnets = {}
  }

  expect_failures = [var.vnets]
}

run "empty_resource_groups_rejected" {
  command = plan

  variables {
    resource_groups = {}
  }

  expect_failures = [var.resource_groups]
}
