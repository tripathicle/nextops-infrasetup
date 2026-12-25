# ============================================================
# GOVERNANCE MODULE — OUTPUTS
# ============================================================

output "policy_definitions" {
  description = "Map of policy definition key -> { id, name }."
  value = {
    for key, definition in azurerm_policy_definition.this :
    key => {
      id   = definition.id
      name = definition.name
    }
  }
}

output "policy_assignments" {
  description = "Map of policy assignment key -> { id, name }."
  value = {
    for key, assignment in azurerm_resource_group_policy_assignment.this :
    key => {
      id   = assignment.id
      name = assignment.name
    }
  }
}

output "resource_group_budgets" {
  description = "Map of budget key -> { id, name }."
  value = {
    for key, budget in azurerm_consumption_budget_resource_group.this :
    key => {
      id   = budget.id
      name = budget.name
    }
  }
}

output "policy_set_definitions" {
  description = "Map of policy set definition key -> { id, name }."
  value = {
    for key, definition in azurerm_policy_set_definition.this :
    key => { id = definition.id, name = definition.name }
  }
}
