output "service_plans" {
  description = "Map of plan key -> { id, name }."
  value       = { for key, plan in azurerm_service_plan.this : key => { id = plan.id, name = plan.name } }
}

output "linux_web_apps" {
  description = "Map of Linux web app key -> { id, name, default_hostname, principal_id }."
  value = {
    for key, app in azurerm_linux_web_app.this : key => {
      id               = app.id
      name             = app.name
      default_hostname = app.default_hostname
      principal_id     = try(app.identity[0].principal_id, null)
    }
  }
}

output "windows_web_apps" {
  description = "Map of Windows web app key -> { id, name, default_hostname, principal_id }."
  value = {
    for key, app in azurerm_windows_web_app.this : key => {
      id               = app.id
      name             = app.name
      default_hostname = app.default_hostname
      principal_id     = try(app.identity[0].principal_id, null)
    }
  }
}
