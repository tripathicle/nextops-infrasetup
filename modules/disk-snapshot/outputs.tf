# ============================================================
# DISK SNAPSHOT MODULE — OUTPUTS
# ============================================================

output "disk_snapshots" {
  description = "Map of snapshot key -> { id, name, disk_size_gb }."
  value = {
    for key, snapshot in azurerm_snapshot.this :
    key => {
      id           = snapshot.id
      name         = snapshot.name
      disk_size_gb = snapshot.disk_size_gb
    }
  }
}
