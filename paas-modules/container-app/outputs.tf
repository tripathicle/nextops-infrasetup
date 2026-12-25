output "container_app_environments" {
  description = "Map of Container App Environment key -> { id, name, default_domain }."
  value = {
    for key, env in azurerm_container_app_environment.this : key => {
      id             = env.id
      name           = env.name
      default_domain = env.default_domain
    }
  }
}

output "container_apps" {
  description = "Map of Container App key -> { id, name, latest_revision_fqdn }."
  value = {
    for key, app in azurerm_container_app.this : key => {
      id                   = app.id
      name                 = app.name
      latest_revision_fqdn = app.latest_revision_fqdn
    }
  }
}
