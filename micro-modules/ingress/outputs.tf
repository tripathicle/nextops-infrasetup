output "application_gateways" {
  description = "Map of Application Gateway key -> { id, name, frontend_ip_configuration_name }."
  value = {
    for key, gw in azurerm_application_gateway.this : key => {
      id               = gw.id
      name             = gw.name
      backend_pool_ids = { for p in gw.backend_address_pool : p.name => p.id }
    }
  }
}
