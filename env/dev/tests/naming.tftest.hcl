# ============================================================
# NAMING TESTS — Parent environment naming guardrails (dev)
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
# Positive: default environment naming is valid
# ----------------------------------------------------------

run "default_project_name_valid" {
  command = plan

  assert {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name)) && length(var.project_name) <= 20
    error_message = "project_name must be lowercase alphanumeric/hyphen, max 20 chars."
  }
}

run "default_resource_group_names_valid" {
  command = plan

  assert {
    condition = alltrue([
      for key, rg in var.resource_groups :
      can(regex("^[a-zA-Z0-9._-]+$", rg.name)) && length(rg.name) <= 90 && !endswith(rg.name, ".")
    ])
    error_message = "All resource group names must be valid Azure RG names."
  }
}

run "default_storage_account_name_valid" {
  command = plan

  assert {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      can(regex("^[a-z0-9]{3,24}$", sa.name))
    ])
    error_message = "Storage account names must be 3-24 lowercase alphanumeric chars."
  }
}

run "default_vmss_names_valid" {
  command = plan

  assert {
    condition = alltrue([
      for key, vmss in var.vmss_scale_sets :
      can(regex("^[a-z0-9-]{3,64}$", vmss.name))
    ])
    error_message = "VMSS names must be 3-64 chars, lowercase alphanumeric and hyphens only."
  }
}

# ----------------------------------------------------------
# Negative: invalid naming is rejected
# ----------------------------------------------------------

run "project_name_uppercase_rejected" {
  command = plan

  variables {
    project_name = "NextOps"
  }

  expect_failures = [var.project_name]
}

run "project_name_length_boundary_21_rejected" {
  command = plan

  variables {
    project_name = "abcdefghij-abcdefghij"
  }

  expect_failures = [var.project_name]
}

run "environment_unknown_rejected" {
  command = plan

  variables {
    environment = "qa"
  }

  expect_failures = [var.environment]
}

run "resource_group_trailing_dot_rejected" {
  command = plan

  variables {
    resource_groups = {
      hub   = { name = "nextops-dev-rg-hub", location = "swedencentral" }
      spoke = { name = "nextops-dev-rg-spoke.", location = "swedencentral" }
    }
  }

  expect_failures = [var.resource_groups]
}

run "resource_group_missing_hub_rejected" {
  command = plan

  variables {
    resource_groups = {
      spoke = { name = "nextops-dev-rg-spoke", location = "swedencentral" }
    }
  }

  expect_failures = [var.resource_groups]
}

run "storage_account_uppercase_rejected" {
  command = plan

  variables {
    storage_accounts = {
      spoke = {
        name                     = "NextOpsDevStore"
        resource_group_key       = "spoke"
        account_tier             = "Standard"
        account_replication_type = "LRS"
        access_tier              = "Hot"
        min_tls_version          = "TLS1_2"
        public_network_access    = "Disabled"
      }
    }
  }

  expect_failures = [var.storage_accounts]
}

run "storage_account_name_too_short_rejected" {
  command = plan

  variables {
    storage_accounts = {
      spoke = {
        name                     = "ab"
        resource_group_key       = "spoke"
        account_tier             = "Standard"
        account_replication_type = "LRS"
        access_tier              = "Hot"
        min_tls_version          = "TLS1_2"
        public_network_access    = "Disabled"
      }
    }
  }

  expect_failures = [var.storage_accounts]
}

run "admin_username_leading_hyphen_rejected" {
  command = plan

  variables {
    admin_username = "-azureuser"
  }

  expect_failures = [var.admin_username]
}

run "admin_username_length_boundary_21_rejected" {
  command = plan

  variables {
    admin_username = "abcdefghijklmnopqrstu"
  }

  expect_failures = [var.admin_username]
}

run "postgresql_server_name_uppercase_rejected" {
  command = plan

  variables {
    postgresql_flexible_servers = {
      primary = {
        name                          = "NextOpsPG"
        resource_group_key            = "spoke"
        version                       = "16"
        administrator_login           = "pgadmin"
        sku_name                      = "B_Standard_B1ms"
        storage_mb                    = 32768
        public_network_access_enabled = true
      }
    }
  }

  expect_failures = [var.postgresql_flexible_servers]
}

run "mysql_server_name_too_short_rejected" {
  command = plan

  variables {
    mysql_flexible_servers = {
      primary = {
        name                  = "my"
        resource_group_key    = "spoke"
        version               = "8.0.21"
        administrator_login   = "mysqladmin"
        sku_name              = "B_Standard_B1ms"
        storage_size_gb       = 20
        public_network_access = "Enabled"
      }
    }
  }

  expect_failures = [var.mysql_flexible_servers]
}
