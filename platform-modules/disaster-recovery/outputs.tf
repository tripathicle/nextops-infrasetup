output "site_recovery_fabrics" {
  description = "Map of ASR fabric key -> { id, name }."
  value       = { for key, fabric in azurerm_site_recovery_fabric.this : key => { id = fabric.id, name = fabric.name } }
}

output "site_recovery_replication_policies" {
  description = "Map of ASR replication policy key -> { id, name }."
  value       = { for key, policy in azurerm_site_recovery_replication_policy.this : key => { id = policy.id, name = policy.name } }
}

output "site_recovery_protection_containers" {
  description = "Map of ASR protection container key -> { id, name }."
  value       = { for key, container in azurerm_site_recovery_protection_container.this : key => { id = container.id, name = container.name } }
}

output "site_recovery_container_mappings" {
  description = "Map of ASR container mapping key -> { id, name }."
  value       = { for key, mapping in azurerm_site_recovery_protection_container_mapping.this : key => { id = mapping.id, name = mapping.name } }
}

output "mssql_failover_groups" {
  description = "Map of SQL failover group key -> { id, name }."
  value       = { for key, group in azurerm_mssql_failover_group.this : key => { id = group.id, name = group.name } }
}

output "strategy_summary" {
  description = "Explicit DR model by workload category (documentation/evidence output)."
  value = {
    iaas                = "Azure Site Recovery fabric/replication policy/container mapping; empty unless configured."
    paas                = "Service-native geo-redundant backup/failover groups; Azure SQL failover groups managed when configured."
    microservices       = "Secondary-region redeployment of AKS/manifests; ACR geo-replication and AKS Backup configured in micro-env; no active-active claim."
    active_active_claim = false
  }
}
