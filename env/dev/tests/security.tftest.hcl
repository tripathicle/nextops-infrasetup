# ============================================================
# SECURITY TESTS — Hardened defaults and guardrails (dev)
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
# Positive: default security posture
# ----------------------------------------------------------

run "default_storage_account_private_and_tls12" {
  command = plan

  assert {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      sa.public_network_access == "Disabled" && sa.min_tls_version == "TLS1_2"
    ])
    error_message = "Storage accounts must disable public network access and require TLS1_2."
  }
}

run "default_storage_containers_private" {
  command = plan

  assert {
    condition = alltrue([
      for key, c in var.storage_containers :
      c.container_access_type == "private"
    ])
    error_message = "Storage containers must be private."
  }
}

run "default_key_vault_hardened" {
  command = plan

  assert {
    condition = alltrue([
      for key, kv in var.key_vaults :
      kv.purge_protection_enabled == true &&
      kv.public_network_access_enabled == false &&
      kv.rbac_authorization_enabled == true
    ])
    error_message = "Key Vault must enable purge protection and RBAC and disable public network access."
  }
}

run "default_nsgs_do_not_allow_public_ssh_or_rdp" {
  command = plan

  assert {
    condition = alltrue([
      for nsg_key, nsg in var.network_security_groups : alltrue([
        for rule_key, rule in nsg.security_rules :
        rule.description != null && length(trimspace(rule.description)) > 0 &&
        rule.priority >= 100 && rule.priority <= 4096 &&
        !(
          rule.direction == "Inbound" &&
          rule.access == "Allow" &&
          contains(["22", "3389"], rule.destination_port_range) &&
          try(rule.source_address_prefix, "") == "*"
        )
      ])
    ])
    error_message = "NSG rules must have descriptions, valid priorities, and never allow public SSH/RDP."
  }
}

run "default_nsg_priorities_unique_per_nsg" {
  command = plan

  assert {
    condition = alltrue([
      for nsg_key, nsg in var.network_security_groups :
      length(distinct([for r in values(nsg.security_rules) : r.priority])) == length(nsg.security_rules)
    ])
    error_message = "NSG rule priorities must be unique within each NSG."
  }
}

run "default_backup_retention_non_negative" {
  command = plan

  assert {
    condition = (
      var.backup_retention_daily_count >= 0 &&
      var.backup_retention_weekly_count >= 0 &&
      var.backup_retention_monthly_count >= 0 &&
      var.backup_retention_yearly_count >= 0
    )
    error_message = "Backup retention counts must be non-negative."
  }
}

# ----------------------------------------------------------
# Negative: insecure configuration rejected
# ----------------------------------------------------------

run "storage_account_public_access_rejected" {
  command = plan

  variables {
    storage_accounts = {
      spoke = {
        name                     = "nextopsdevstorespoke"
        resource_group_key       = "spoke"
        account_tier             = "Standard"
        account_replication_type = "LRS"
        access_tier              = "Hot"
        min_tls_version          = "TLS1_2"
        public_network_access    = "Enabled"
      }
    }
  }

  expect_failures = [var.storage_accounts]
}

run "storage_container_blob_access_rejected" {
  command = plan

  variables {
    storage_containers = {
      app_uploads = {
        name                  = "app-uploads"
        storage_account_key   = "spoke"
        container_access_type = "blob"
      }
    }
  }

  expect_failures = [var.storage_containers]
}

run "storage_container_container_access_rejected" {
  command = plan

  variables {
    storage_containers = {
      app_uploads = {
        name                  = "app-uploads"
        storage_account_key   = "spoke"
        container_access_type = "container"
      }
    }
  }

  expect_failures = [var.storage_containers]
}

run "invalid_ssh_key_rejected" {
  command = plan

  variables {
    admin_ssh_public_key = "not-a-valid-key"
  }

  expect_failures = [var.admin_ssh_public_key]
}

run "empty_postgresql_password_rejected" {
  command = plan

  variables {
    postgresql_admin_password = ""
  }

  expect_failures = [var.postgresql_admin_password]
}

run "empty_rabbitmq_password_rejected" {
  command = plan

  variables {
    rabbitmq_admin_password = ""
  }

  expect_failures = [var.rabbitmq_admin_password]
}

run "whitespace_mysql_password_rejected" {
  command = plan

  variables {
    mysql_admin_password = "   "
  }

  expect_failures = [var.mysql_admin_password]
}

run "key_vault_empty_rejected" {
  command = plan

  variables {
    key_vaults = {}
  }

  expect_failures = [var.key_vaults]
}
