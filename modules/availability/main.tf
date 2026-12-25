# ============================================================
# AVAILABILITY MODULE — AzureRM 5.16.0
# ============================================================
# Proximity Placement Groups and Availability Sets.
# ============================================================

resource "azurerm_proximity_placement_group" "this" {
  for_each = var.proximity_placement_groups

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  allowed_vm_sizes    = length(each.value.allowed_vm_sizes) > 0 ? each.value.allowed_vm_sizes : null
  zone                = each.value.zone
  tags                = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Proximity Placement Group name must not be empty."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = each.value.zone == null || length(each.value.allowed_vm_sizes) > 0
      error_message = "allowed_vm_sizes must be set when zone is specified."
    }

    precondition {
      condition     = each.value.zone == null || contains(["1", "2", "3"], each.value.zone)
      error_message = "zone must be '1', '2' or '3'."
    }
  }
}

resource "azurerm_availability_set" "this" {
  for_each = var.availability_sets

  name                         = each.value.name
  resource_group_name          = var.resource_groups[each.value.resource_group_key].name
  location                     = var.resource_groups[each.value.resource_group_key].location
  platform_update_domain_count = each.value.platform_update_domain_count
  platform_fault_domain_count  = each.value.platform_fault_domain_count
  proximity_placement_group_id = each.value.proximity_placement_group_key != null ? azurerm_proximity_placement_group.this[each.value.proximity_placement_group_key].id : null
  managed                      = each.value.managed
  tags                         = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Availability Set name must not be empty."
    }

    precondition {
      condition     = each.value.platform_update_domain_count >= 1 && each.value.platform_update_domain_count <= 20
      error_message = "platform_update_domain_count must be between 1 and 20."
    }

    precondition {
      condition     = each.value.platform_fault_domain_count >= 1 && each.value.platform_fault_domain_count <= 5
      error_message = "platform_fault_domain_count must be between 1 and 5."
    }

    precondition {
      condition     = each.value.proximity_placement_group_key == null || contains(keys(var.proximity_placement_groups), each.value.proximity_placement_group_key)
      error_message = "proximity_placement_group_key does not exist."
    }
  }
}
