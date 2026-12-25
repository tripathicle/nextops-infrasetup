# ============================================================
# DISK SNAPSHOT MODULE — AzureRM 5.16.0
# ============================================================
# Managed disk snapshots with private access defaults.
# ============================================================

resource "azurerm_snapshot" "this" {
  for_each = var.disk_snapshots

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.resource_groups[each.value.resource_group_key].location
  create_option                 = each.value.create_option
  source_resource_id            = each.value.source_resource_id
  source_uri                    = each.value.source_uri
  storage_account_id            = each.value.storage_account_id
  disk_size_gb                  = each.value.disk_size_gb
  incremental_enabled           = each.value.incremental_enabled
  network_access_policy         = each.value.network_access_policy
  public_network_access_enabled = each.value.public_network_access_enabled
  tags                          = var.common_tags

  dynamic "encryption_settings" {
    for_each = each.value.encryption_settings == null ? [] : [each.value.encryption_settings]
    content {
      disk_encryption_key {
        secret_url      = encryption_settings.value.disk_encryption_key.secret_url
        source_vault_id = encryption_settings.value.disk_encryption_key.source_vault_id
      }

      dynamic "key_encryption_key" {
        for_each = encryption_settings.value.key_encryption_key == null ? [] : [encryption_settings.value.key_encryption_key]
        content {
          key_url         = key_encryption_key.value.key_url
          source_vault_id = key_encryption_key.value.source_vault_id
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Snapshot name must not be empty."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = contains(["Copy", "CopyStart", "Import"], each.value.create_option)
      error_message = "create_option must be Copy, CopyStart or Import."
    }

    precondition {
      condition     = (each.value.source_resource_id != null) != (each.value.source_uri != null)
      error_message = "Specify exactly one of source_resource_id or source_uri."
    }

    precondition {
      condition     = contains(["AllowAll", "AllowPrivate", "DenyAll"], each.value.network_access_policy)
      error_message = "network_access_policy must be AllowAll, AllowPrivate or DenyAll."
    }
  }
}
