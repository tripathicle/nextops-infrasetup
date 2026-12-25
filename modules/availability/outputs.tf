# ============================================================
# AVAILABILITY MODULE — OUTPUTS
# ============================================================

output "proximity_placement_groups" {
  description = "Map of PPG key -> { id, name }."
  value = {
    for key, ppg in azurerm_proximity_placement_group.this :
    key => {
      id   = ppg.id
      name = ppg.name
    }
  }
}

output "availability_sets" {
  description = "Map of availability set key -> { id, name }."
  value = {
    for key, set in azurerm_availability_set.this :
    key => {
      id   = set.id
      name = set.name
    }
  }
}
