# ============================================================
# MYSQL FLEXIBLE SERVER MODULE — OUTPUTS
# ============================================================

output "mysql_flexible_servers" {
  description = "Map of server key -> { id, name, fqdn, administrator_login }."
  value = {
    for key, server in azurerm_mysql_flexible_server.this :
    key => {
      id                  = server.id
      name                = server.name
      fqdn                = server.fqdn
      administrator_login = server.administrator_login
    }
  }
}

output "mysql_databases" {
  description = "Map of database key -> { id, name, server_key }."
  value = {
    for key, db in azurerm_mysql_flexible_database.this :
    key => {
      id         = db.id
      name       = db.name
      server_key = var.mysql_databases[key].server_key
    }
  }
}