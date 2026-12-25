output "storage_accounts" {
  description = "Map of storage account key -> { id, name, primary_blob_endpoint }."
  value = {
    for key, sa in azurerm_storage_account.this : key => {
      id                    = sa.id
      name                  = sa.name
      primary_blob_endpoint = sa.primary_blob_endpoint
    }
  }
}

output "storage_containers" {
  description = "Map of container key -> { id, name, storage_account_key }."
  value = {
    for key, c in azurerm_storage_container.this : key => {
      id                  = c.id
      name                = c.name
      storage_account_key = var.storage_containers[key].storage_account_key
    }
  }
}

output "storage_file_shares" {
  description = "Map of file share key -> { id, name, storage_account_key }."
  value = {
    for key, s in azurerm_storage_share.this : key => {
      id                  = s.id
      name                = s.name
      storage_account_key = var.storage_file_shares[key].storage_account_key
    }
  }
}

output "storage_management_policies" {
  description = "Map of lifecycle policy key -> { id, storage_account_key }."
  value = {
    for key, p in azurerm_storage_management_policy.this : key => {
      id                  = p.id
      storage_account_key = var.storage_management_policies[key].storage_account_key
    }
  }
}
