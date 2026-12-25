# ============================================================
# DEDICATED HOST MODULE — OUTPUTS
# ============================================================

output "dedicated_host_groups" {
  description = "Map of host group key -> { id, name, hosts = map of host name -> id }."
  value = {
    for key, group in azurerm_dedicated_host_group.this :
    key => {
      id   = group.id
      name = group.name
      hosts = {
        for host_key, host in azurerm_dedicated_host.this :
        host.name => host.id if local.hosts_map[host_key].group_key == key
      }
    }
  }
}
