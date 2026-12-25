output "postgresql_flexible_servers" {
  description = "Map of server key -> { id, name, fqdn, administrator_login }."
  value = {
    for key, server in azurerm_postgresql_flexible_server.this : key => {
      id                  = server.id
      name                = server.name
      fqdn                = server.fqdn
      administrator_login = server.administrator_login
    }
  }
}

output "postgresql_databases" {
  description = "Map of database key -> { id, name, server_key }."
  value = {
    for key, db in azurerm_postgresql_flexible_server_database.this : key => {
      id         = db.id
      name       = db.name
      server_key = var.postgresql_databases[key].server_key
    }
  }
}

output "postgresql_configurations" {
  description = "Map of configuration key -> { id, name, server_key }."
  value = {
    for key, cfg in azurerm_postgresql_flexible_server_configuration.this : key => {
      id         = cfg.id
      name       = cfg.name
      server_key = var.postgresql_configurations[key].server_key
    }
  }
}
