# Shared disaster-recovery module. ASR resources cover IaaS VM replication;
# SQL failover groups support PaaS geo-DR. Microservices DR relies on
# secondary-region redeployment plus ACR replication/AKS backup configured
# in the micro environment roots. Empty maps create no resources.

resource "azurerm_site_recovery_fabric" "this" {
  for_each = var.site_recovery_fabrics

  name                = each.value.name
  location            = each.value.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  recovery_vault_name = each.value.recovery_vault_name

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_site_recovery_replication_policy" "this" {
  for_each = var.site_recovery_replication_policies

  name                                                 = each.value.name
  resource_group_name                                  = var.resource_groups[each.value.resource_group_key].name
  recovery_vault_name                                  = each.value.recovery_vault_name
  recovery_point_retention_in_minutes                  = each.value.recovery_point_retention_in_minutes
  application_consistent_snapshot_frequency_in_minutes = each.value.application_consistent_snapshot_frequency_in_minutes

  lifecycle {
    precondition {
      condition     = each.value.recovery_point_retention_in_minutes > 0
      error_message = "recovery_point_retention_in_minutes must be greater than 0."
    }
    precondition {
      condition     = each.value.application_consistent_snapshot_frequency_in_minutes > 0
      error_message = "application_consistent_snapshot_frequency_in_minutes must be greater than 0."
    }
  }
}

resource "azurerm_site_recovery_protection_container" "this" {
  for_each = var.site_recovery_protection_containers

  name                 = each.value.name
  resource_group_name  = var.resource_groups[each.value.resource_group_key].name
  recovery_vault_name  = each.value.recovery_vault_name
  recovery_fabric_name = azurerm_site_recovery_fabric.this[each.value.fabric_key].name

  lifecycle {
    precondition {
      condition     = contains(keys(var.site_recovery_fabrics), each.value.fabric_key)
      error_message = "fabric_key '${each.value.fabric_key}' does not exist in site_recovery_fabrics."
    }
  }
}

resource "azurerm_site_recovery_protection_container_mapping" "this" {
  for_each = var.site_recovery_container_mappings

  name                                      = each.value.name
  resource_group_name                       = var.resource_groups[each.value.resource_group_key].name
  recovery_vault_name                       = each.value.recovery_vault_name
  recovery_fabric_name                      = azurerm_site_recovery_fabric.this[each.value.source_fabric_key].name
  recovery_source_protection_container_name = azurerm_site_recovery_protection_container.this[each.value.source_container_key].name
  recovery_target_protection_container_id   = azurerm_site_recovery_protection_container.this[each.value.target_container_key].id
  recovery_replication_policy_id            = azurerm_site_recovery_replication_policy.this[each.value.replication_policy_key].id

  lifecycle {
    precondition {
      condition     = contains(keys(var.site_recovery_fabrics), each.value.source_fabric_key)
      error_message = "source_fabric_key does not exist."
    }
    precondition {
      condition     = contains(keys(var.site_recovery_protection_containers), each.value.source_container_key)
      error_message = "source_container_key does not exist."
    }
    precondition {
      condition     = contains(keys(var.site_recovery_protection_containers), each.value.target_container_key)
      error_message = "target_container_key does not exist."
    }
    precondition {
      condition     = contains(keys(var.site_recovery_replication_policies), each.value.replication_policy_key)
      error_message = "replication_policy_key does not exist."
    }
  }
}

resource "azurerm_mssql_failover_group" "this" {
  for_each = var.mssql_failover_groups

  name      = each.value.name
  server_id = each.value.server_id

  partner_server {
    id = each.value.partner_server_id
  }

  read_write_endpoint_failover_policy {
    mode          = each.value.failover_policy_mode
    grace_minutes = each.value.failover_policy_mode == "Automatic" ? each.value.grace_minutes : null
  }

  lifecycle {
    precondition {
      condition     = contains(["Automatic", "Manual"], each.value.failover_policy_mode)
      error_message = "failover_policy_mode must be Automatic or Manual."
    }
  }
}
