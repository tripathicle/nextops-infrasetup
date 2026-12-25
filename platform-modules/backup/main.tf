# ============================================================
# AZURE BACKUP MODULE â€” AzureRM 5.16.0
# ============================================================
# Recovery Services Vault + VM Backup Policy + VM Protection.
#
# AzureRM 5.x note:
#   soft_delete_enabled REMOVED from azurerm_recovery_services_vault.
#   Soft delete is always enabled by Azure "secure by default".
# ============================================================

resource "azurerm_recovery_services_vault" "this" {
  name                = var.recovery_services_vault_name
  location            = var.resource_groups[var.recovery_services_vault_resource_group_key].location
  resource_group_name = var.resource_groups[var.recovery_services_vault_resource_group_key].name

  sku = "Standard"

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), var.recovery_services_vault_resource_group_key)
      error_message = "recovery_services_vault_resource_group_key '${var.recovery_services_vault_resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_backup_policy_vm" "this" {
  name                = var.backup_policy_name
  resource_group_name = var.resource_groups[var.recovery_services_vault_resource_group_key].name
  recovery_vault_name = azurerm_recovery_services_vault.this.name

  policy_type = var.backup_policy_type
  timezone    = var.backup_timezone

  backup {
    frequency = var.backup_frequency
    time      = var.backup_time
  }

  retention_daily {
    count = var.retention_daily_count
  }

  dynamic "retention_weekly" {
    for_each = var.retention_weekly_count > 0 ? [1] : []
    content {
      count    = var.retention_weekly_count
      weekdays = var.backup_weekdays
    }
  }

  dynamic "retention_monthly" {
    for_each = var.retention_monthly_count > 0 ? [1] : []
    content {
      count    = var.retention_monthly_count
      weekdays = var.backup_weekdays
      weeks    = [var.backup_week_of_month]
    }
  }

  dynamic "retention_yearly" {
    for_each = var.retention_yearly_count > 0 ? [1] : []
    content {
      count    = var.retention_yearly_count
      weekdays = var.backup_weekdays
      weeks    = [var.backup_week_of_month]
      months   = [var.backup_month]
    }
  }

  lifecycle {
    precondition {
      condition     = contains(["V1", "V2"], var.backup_policy_type)
      error_message = "backup_policy_type must be 'V1' or 'V2'."
    }

    precondition {
      condition     = contains(["Daily", "Weekly"], var.backup_frequency)
      error_message = "backup_frequency must be 'Daily' or 'Weekly'."
    }
  }
}

resource "azurerm_backup_protected_vm" "this" {
  for_each = var.vm_backup_protection

  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  recovery_vault_name = azurerm_recovery_services_vault.this.name

  source_vm_id     = each.value.vm_id
  backup_policy_id = azurerm_backup_policy_vm.this.id

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.vm_id)) > 0
      error_message = "vm_id must not be empty."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}
resource "azurerm_data_protection_backup_vault" "this" {
  for_each = var.data_protection_vaults

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  datastore_type      = each.value.datastore_type
  redundancy          = each.value.redundancy
  soft_delete         = each.value.soft_delete

  dynamic "identity" {
    for_each = each.value.identity_type == null ? [] : [each.value.identity_type]
    content {
      type         = identity.value
      identity_ids = identity.value == "UserAssigned" ? each.value.identity_ids : null
    }
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
    precondition {
      condition     = contains(["VaultStore", "OperationalStore"], each.value.datastore_type)
      error_message = "datastore_type must be VaultStore or OperationalStore."
    }
    precondition {
      condition     = contains(["GeoRedundant", "LocallyRedundant", "ZoneRedundant"], each.value.redundancy)
      error_message = "redundancy must be GeoRedundant, LocallyRedundant or ZoneRedundant."
    }
  }
}

resource "azurerm_data_protection_backup_policy_kubernetes_cluster" "this" {
  for_each = var.kubernetes_backups

  name                            = "${each.value.name}-policy"
  resource_group_name             = var.resource_groups[each.value.resource_group_key].name
  vault_name                      = azurerm_data_protection_backup_vault.this[each.value.vault_key].name
  backup_repeating_time_intervals = each.value.backup_repeating_time_intervals

  default_retention_rule {
    life_cycle {
      data_store_type = each.value.default_retention_data_store_type
      duration        = each.value.default_retention_duration
    }
  }

  lifecycle {
    precondition {
      condition     = contains(keys(var.data_protection_vaults), each.value.vault_key)
      error_message = "vault_key '${each.value.vault_key}' does not exist in data_protection_vaults."
    }
    precondition {
      condition     = length(each.value.backup_repeating_time_intervals) > 0
      error_message = "At least one backup_repeating_time_intervals entry is required."
    }
  }
}

resource "azurerm_data_protection_backup_instance_kubernetes_cluster" "this" {
  for_each = var.kubernetes_backups

  name                         = each.value.name
  location                     = each.value.location
  vault_id                     = azurerm_data_protection_backup_vault.this[each.value.vault_key].id
  kubernetes_cluster_id        = each.value.kubernetes_cluster_id
  snapshot_resource_group_name = each.value.snapshot_resource_group_name
  backup_policy_id             = azurerm_data_protection_backup_policy_kubernetes_cluster.this[each.key].id

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.kubernetes_cluster_id)) > 0
      error_message = "kubernetes_cluster_id must not be empty."
    }
  }
}

