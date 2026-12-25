# Microservices parent-root plan tests with mocked AzureRM provider.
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

  mock_resource "azurerm_kubernetes_cluster" {
    defaults = {
      kubelet_identity = [{
        object_id = "00000000-0000-0000-0000-000000000001"
      }]
    }
  }
}

run "plan_microservices_environment" {
  command = plan

  assert {
    condition = alltrue([
      for key, cluster in var.kubernetes_clusters :
      cluster.private_cluster_enabled &&
      cluster.oidc_issuer_enabled &&
      cluster.workload_identity_enabled &&
      cluster.local_account_disabled
    ])
    error_message = "AKS clusters must be private with OIDC/workload identity and local accounts disabled."
  }

  assert {
    condition = alltrue([
      for key, acr in var.container_registries : acr.admin_enabled == false
    ])
    error_message = "ACR admin account must be disabled; use managed identity/RBAC."
  }

  assert {
    condition = alltrue([
      for key, ra in var.role_assignment_requests :
      !contains(["Owner", "Contributor", "User Access Administrator"], ra.role_definition_name)
    ])
    error_message = "Role assignments must be least-privilege (no Owner/Contributor/UAA)."
  }

  assert {
    condition = alltrue([
      for key, assignment in var.compliance_policy_assignments : assignment.enforce == false
    ])
    error_message = "Compliance assignments must be audit-first (enforce = false)."
  }
}
