output "cosmosdb_accounts" {
  description = "Map of Cosmos DB account key -> { id, name, endpoint }."
  value = {
    for key, account in azurerm_cosmosdb_account.this : key => {
      id       = account.id
      name     = account.name
      endpoint = account.endpoint
    }
  }
}

output "cosmosdb_sql_databases" {
  description = "Map of Cosmos DB SQL database key -> { id, name, account_key }."
  value = {
    for key, db in azurerm_cosmosdb_sql_database.this : key => {
      id          = db.id
      name        = db.name
      account_key = var.cosmosdb_sql_databases[key].account_key
    }
  }
}

output "cosmosdb_sql_containers" {
  description = "Map of Cosmos DB SQL container key -> { id, name, database_key }."
  value = {
    for key, c in azurerm_cosmosdb_sql_container.this : key => {
      id           = c.id
      name         = c.name
      database_key = var.cosmosdb_sql_containers[key].database_key
    }
  }
}
