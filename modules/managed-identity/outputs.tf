# ============================================================
# MANAGED IDENTITY + RBAC MODULE — OUTPUTS
# ============================================================

output "identities" {
  description = "Map of identity key -> { id, name, client_id, principal_id, tenant_id, resource_group_name }."
  value = {
    for key, identity in azurerm_user_assigned_identity.this :
    key => {
      id                  = identity.id
      name                = identity.name
      client_id           = identity.client_id
      principal_id        = identity.principal_id
      tenant_id           = identity.tenant_id
      resource_group_name = identity.resource_group_name
    }
  }
}

output "role_assignments" {
  description = "Map of role assignment key -> { id, scope, principal_id }."
  value = {
    for key, assignment in azurerm_role_assignment.this :
    key => {
      id           = assignment.id
      scope        = assignment.scope
      principal_id = assignment.principal_id
    }
  }
}
