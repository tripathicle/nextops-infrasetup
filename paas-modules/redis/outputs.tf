output "managed_redis_instances" {
  description = "Map of Azure Managed Redis key -> { id, name, hostname }."
  value = {
    for key, redis in azurerm_managed_redis.this : key => {
      id       = redis.id
      name     = redis.name
      hostname = redis.hostname
    }
  }
}
