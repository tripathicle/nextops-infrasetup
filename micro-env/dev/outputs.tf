output "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  value       = module.resource_group.resource_groups
}

output "kubernetes_clusters" {
  description = "Map of AKS cluster key -> { id, name, fqdn, private_fqdn, oidc_issuer_url, principal_id, kubelet_identity_object_id, key_vault_secrets_provider_identity }."
  value       = module.aks.kubernetes_clusters
}

output "node_pools" {
  description = "Map of AKS node pool key -> { id, name, cluster_key }."
  value       = module.aks.node_pools
}

output "container_registries" {
  description = "Map of ACR key -> { id, name, login_server, principal_id }."
  value       = module.acr.container_registries
}

output "managed_identities" {
  description = "Map of managed identity key -> { id, name, client_id, principal_id, tenant_id }."
  value       = module.workload_identity.managed_identities
}

output "federated_identity_credentials" {
  description = "Map of federated identity credential key -> { id, name, identity_key }."
  value       = module.workload_identity.federated_identity_credentials
}

output "role_assignments" {
  description = "Map of root-level least-privilege role assignment key -> { id, scope, principal_id }."
  value = {
    for key, ra in azurerm_role_assignment.this : key => {
      id           = ra.id
      scope        = ra.scope
      principal_id = ra.principal_id
    }
  }
}

output "application_gateways" {
  description = "Map of ingress Application Gateway key -> { id, name, backend_pool_ids }."
  value       = module.ingress.application_gateways
}

output "public_ips" {
  description = "Map of ingress public IP key -> { id, name, ip_address, fqdn, zones, sku }."
  value       = length(module.public_ip) > 0 ? module.public_ip[0].public_ips : {}
}

output "private_endpoints" {
  description = "Map of private endpoint key -> { id, name, private_ip_address }."
  value       = module.private_endpoint.private_endpoints
}

output "monitoring" {
  description = "Shared monitoring outputs."
  value       = module.monitoring.monitoring
  sensitive   = true
}

output "backup" {
  description = "Shared backup outputs."
  value       = module.backup.backup
}

output "data_protection_vaults" {
  description = "Map of Backup Vault key -> { id, name }."
  value       = module.backup.data_protection_vaults
}

output "kubernetes_backups" {
  description = "Map of AKS backup key -> { id, name }."
  value       = module.backup.kubernetes_backups
}

output "compliance" {
  description = "Compliance policy/initiative/assignment outputs."
  value = {
    policy_definitions     = module.compliance.policy_definitions
    policy_set_definitions = module.compliance.policy_set_definitions
    policy_assignments     = module.compliance.policy_assignments
  }
}

output "disaster_recovery" {
  description = "DR strategy and configured resources."
  value       = module.disaster_recovery.strategy_summary
}
