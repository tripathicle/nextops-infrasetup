output "managed_identities" {
  description = "Map of managed identity key -> { id, name, client_id, principal_id, tenant_id }."
  value = {
    for key, mi in azurerm_user_assigned_identity.this : key => {
      id           = mi.id
      name         = mi.name
      client_id    = mi.client_id
      principal_id = mi.principal_id
      tenant_id    = mi.tenant_id
    }
  }
}

output "role_assignments" {
  description = "Map of role assignment key -> { id, scope, principal_id }."
  value = {
    for key, ra in azurerm_role_assignment.this : key => {
      id           = ra.id
      scope        = ra.scope
      principal_id = ra.principal_id
    }
  }
}

output "federated_identity_credentials" {
  description = "Map of federated identity credential key -> { id, name, identity_key }."
  value = {
    for key, fed in azurerm_federated_identity_credential.this : key => {
      id           = fed.id
      name         = fed.name
      identity_key = var.federated_identity_credentials[key].identity_key
    }
  }
}
