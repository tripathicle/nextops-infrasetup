output "policy_definitions" {
  description = "Map of compliance policy definition key -> { id, name }."
  value = {
    for key, definition in azurerm_policy_definition.this :
    key => { id = definition.id, name = definition.name }
  }
}

output "policy_set_definitions" {
  description = "Map of compliance initiative key -> { id, name }."
  value = {
    for key, definition in azurerm_policy_set_definition.this :
    key => { id = definition.id, name = definition.name }
  }
}

output "policy_assignments" {
  description = "Map of compliance assignment key -> { id, name }."
  value = {
    for key, assignment in azurerm_resource_group_policy_assignment.this :
    key => { id = assignment.id, name = assignment.name }
  }
}
