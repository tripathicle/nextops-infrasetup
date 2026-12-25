output "private_dns_zones" {
  description = "Map of zone key -> { id, name }."
  value       = { for key, zone in azurerm_private_dns_zone.this : key => { id = zone.id, name = zone.name } }
}

output "private_dns_zone_vnet_links" {
  description = "Map of link key -> { id, name }."
  value       = { for key, link in azurerm_private_dns_zone_virtual_network_link.this : key => { id = link.id, name = link.name } }
}
