output "mssql_servers" {
  description = "Map of SQL server key -> { id, name, fqdn }."
  value = {
    for key, server in azurerm_mssql_server.this : key => {
      id   = server.id
      name = server.name
      fqdn = server.fully_qualified_domain_name
    }
  }
}

output "mssql_databases" {
  description = "Map of SQL database key -> { id, name, server_key }."
  value = {
    for key, db in azurerm_mssql_database.this : key => {
      id         = db.id
      name       = db.name
      server_key = var.mssql_databases[key].server_key
    }
  }
}

output "mssql_elastic_pools" {
  description = "Map of SQL elastic pool key -> { id, name, server_key }."
  value = {
    for key, pool in azurerm_mssql_elasticpool.this : key => {
      id         = pool.id
      name       = pool.name
      server_key = var.mssql_elastic_pools[key].server_key
    }
  }
}
