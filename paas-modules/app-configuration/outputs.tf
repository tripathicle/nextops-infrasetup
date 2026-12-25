output "app_configuration_stores" {
  description = "Map of App Configuration store key -> { id, name, endpoint }."
  value = {
    for key, store in azurerm_app_configuration.this : key => {
      id       = store.id
      name     = store.name
      endpoint = store.endpoint
    }
  }
}

output "app_configuration_keys" {
  description = "Map of App Configuration key -> { id, key, configuration_store_key }."
  value = {
    for key, cfg in azurerm_app_configuration_key.this : key => {
      id                      = cfg.id
      key                     = cfg.key
      configuration_store_key = var.app_configuration_keys[key].configuration_store_key
    }
  }
}
