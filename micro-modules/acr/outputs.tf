output "container_registries" {
  description = "Map of ACR key -> { id, name, login_server, principal_id }."
  value = {
    for key, acr in azurerm_container_registry.this : key => {
      id           = acr.id
      name         = acr.name
      login_server = acr.login_server
      principal_id = try(acr.identity[0].principal_id, null)
    }
  }
}
