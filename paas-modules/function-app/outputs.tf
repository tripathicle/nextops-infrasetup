output "function_plans" {
  description = "Map of function plan key -> { id, name }."
  value       = { for key, plan in azurerm_service_plan.this : key => { id = plan.id, name = plan.name } }
}

output "linux_function_apps" {
  description = "Map of Linux Function App key -> { id, name, default_hostname }."
  value = {
    for key, app in azurerm_linux_function_app.this : key => {
      id               = app.id
      name             = app.name
      default_hostname = app.default_hostname
    }
  }
}

output "windows_function_apps" {
  description = "Map of Windows Function App key -> { id, name, default_hostname }."
  value = {
    for key, app in azurerm_windows_function_app.this : key => {
      id               = app.id
      name             = app.name
      default_hostname = app.default_hostname
    }
  }
}
