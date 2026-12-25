# ============================================================
# VM EXTENSIONS MODULE — AzureRM 5.16.0
# ============================================================
# Virtual machine and VMSS extensions (custom script, Azure Monitor
# Agent Linux/Windows, etc.). Extension settings are passed as JSON.
# ============================================================

resource "azurerm_virtual_machine_extension" "vm" {
  for_each = var.vm_extensions

  name                        = each.value.name
  virtual_machine_id          = each.value.virtual_machine_id
  publisher                   = each.value.publisher
  type                        = each.value.type
  type_handler_version        = each.value.type_handler_version
  auto_upgrade_minor_version  = each.value.auto_upgrade_minor_version
  automatic_upgrade_enabled   = each.value.automatic_upgrade_enabled
  settings                    = each.value.settings
  protected_settings          = each.value.protected_settings
  provision_after_extensions  = each.value.provision_after_extensions
  failure_suppression_enabled = each.value.failure_suppression_enabled
  tags                        = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0 && length(trimspace(each.value.virtual_machine_id)) > 0
      error_message = "VM extension requires name and virtual_machine_id."
    }

    precondition {
      condition     = length(trimspace(each.value.publisher)) > 0 && length(trimspace(each.value.type)) > 0 && length(trimspace(each.value.type_handler_version)) > 0
      error_message = "VM extension requires publisher, type and type_handler_version."
    }

    precondition {
      condition     = each.value.settings == null || can(jsondecode(each.value.settings))
      error_message = "VM extension settings must be valid JSON when provided."
    }

    precondition {
      condition     = each.value.protected_settings == null || can(jsondecode(each.value.protected_settings))
      error_message = "VM extension protected_settings must be valid JSON when provided."
    }
  }
}

resource "azurerm_virtual_machine_scale_set_extension" "vmss" {
  for_each = var.vmss_extensions

  name                         = each.value.name
  virtual_machine_scale_set_id = each.value.virtual_machine_scale_set_id
  publisher                    = each.value.publisher
  type                         = each.value.type
  type_handler_version         = each.value.type_handler_version
  auto_upgrade_minor_version   = each.value.auto_upgrade_minor_version
  automatic_upgrade_enabled    = each.value.automatic_upgrade_enabled
  settings                     = each.value.settings
  protected_settings           = each.value.protected_settings
  provision_after_extensions   = each.value.provision_after_extensions
  failure_suppression_enabled  = each.value.failure_suppression_enabled

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0 && length(trimspace(each.value.virtual_machine_scale_set_id)) > 0
      error_message = "VMSS extension requires name and virtual_machine_scale_set_id."
    }

    precondition {
      condition     = length(trimspace(each.value.publisher)) > 0 && length(trimspace(each.value.type)) > 0 && length(trimspace(each.value.type_handler_version)) > 0
      error_message = "VMSS extension requires publisher, type and type_handler_version."
    }

    precondition {
      condition     = each.value.settings == null || can(jsondecode(each.value.settings))
      error_message = "VMSS extension settings must be valid JSON when provided."
    }

    precondition {
      condition     = each.value.protected_settings == null || can(jsondecode(each.value.protected_settings))
      error_message = "VMSS extension protected_settings must be valid JSON when provided."
    }
  }
}
