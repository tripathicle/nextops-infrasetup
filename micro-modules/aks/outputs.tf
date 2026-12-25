output "kubernetes_clusters" {
  description = "Map of AKS cluster key -> { id, name, fqdn, private_fqdn, oidc_issuer_url, principal_id, kubelet_identity_object_id, key_vault_secrets_provider_identity }."
  value = {
    for key, cluster in azurerm_kubernetes_cluster.this : key => {
      id                                  = cluster.id
      name                                = cluster.name
      fqdn                                = cluster.fqdn
      private_fqdn                        = cluster.private_fqdn
      oidc_issuer_url                     = cluster.oidc_issuer_url
      principal_id                        = try(cluster.identity[0].principal_id, null)
      kubelet_identity_object_id          = try(cluster.kubelet_identity[0].object_id, null)
      key_vault_secrets_provider_identity = try(cluster.key_vault_secrets_provider[0].secret_identity[0].client_id, null)
    }
  }
}

output "node_pools" {
  description = "Map of AKS node pool key -> { id, name, cluster_key }."
  value = {
    for key, pool in azurerm_kubernetes_cluster_node_pool.this : key => {
      id          = pool.id
      name        = pool.name
      cluster_key = var.node_pools[key].cluster_key
    }
  }
}
