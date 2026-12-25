output "private_endpoints" {
  description = "Map of private endpoint key -> { id, name, private_ip_address }."
  value = {
    for key, pe in azurerm_private_endpoint.this : key => {
      id                 = pe.id
      name               = pe.name
      private_ip_address = try(pe.private_service_connection[0].private_ip_address, null)
    }
  }
}
