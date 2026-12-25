output "api_management_services" {
  description = "Map of API Management key -> { id, name, gateway_url, portal_url }."
  value = {
    for key, apim in azurerm_api_management.this : key => {
      id          = apim.id
      name        = apim.name
      gateway_url = apim.gateway_url
      portal_url  = apim.portal_url
    }
  }
}
