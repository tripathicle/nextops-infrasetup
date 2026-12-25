# PaaS parent-root plan tests with mocked AzureRM provider.
# No Azure credentials or real APIs are used.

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

run "plan_paas_environment" {
  command = plan

  assert {
    condition = (
      length(var.resource_groups) > 0 &&
      length(var.vnets) > 0 &&
      length(var.subnets) > 0 &&
      length(var.key_vaults) > 0 &&
      length(var.private_endpoint_requests) > 0
    )
    error_message = "PaaS root must configure network, Key Vault and private endpoint requests."
  }

  assert {
    condition = (
      length(var.storage_accounts) > 0 &&
      alltrue([for key, sa in var.storage_accounts : sa.shared_access_key_enabled == false])
    )
    error_message = "Storage accounts must disable shared access keys (Entra ID only)."
  }

  assert {
    condition = alltrue([
      for key, assignment in var.compliance_policy_assignments : assignment.enforce == false
    ])
    error_message = "Compliance assignments must be audit-first (enforce = false) by default."
  }
}
