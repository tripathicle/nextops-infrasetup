# ============================================================
# VMSS MODULE — INPUT VARIABLES
# ============================================================

variable "vmss_scale_sets" {
  description = "Map of VMSS key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    sku           = string
    instances     = number
    upgrade_mode  = optional(string, "Automatic")
    overprovision = optional(bool, true)

    admin_username        = string
    admin_password        = optional(string, null)
    disable_password_auth = bool
    ssh_public_key        = optional(string, null)

    zones = optional(list(string), ["1", "2", "3"])

    automatic_instance_repair_enabled = optional(bool, false)
    boot_diagnostics_enabled          = optional(bool, true)

    load_balancer_backend_pool_ids = optional(list(string), [])

    proximity_placement_group_id = optional(string, null)

    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)

    data_disks = optional(list(object({
      name                   = string
      caching                = string
      create_option          = optional(string, "Empty")
      disk_size_gb           = number
      lun                    = number
      storage_account_type   = string
      disk_encryption_set_id = optional(string, null)
    })), [])

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = object({
      storage_account_type   = string
      caching                = string
      disk_size_gb           = number
      disk_encryption_set_id = optional(string, null)
    })

    custom_data = optional(string, "")
  }))

  validation {
    condition     = length(var.vmss_scale_sets) > 0
    error_message = "At least one VMSS must be defined."
  }

  validation {
    condition = alltrue([
      for key, vmss in var.vmss_scale_sets :
      vmss.identity == null || (
        contains(["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], vmss.identity.type) &&
        (!contains(["UserAssigned", "SystemAssigned, UserAssigned"], vmss.identity.type) || length(vmss.identity.identity_ids) > 0)
      )
    ])
    error_message = "VMSS identity type must be SystemAssigned, UserAssigned or 'SystemAssigned, UserAssigned'; identity_ids is required for UserAssigned."
  }
}

variable "admin_ssh_public_key" {
  description = "SSH public key fallback for VMSS."
  type        = string
  sensitive   = true
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "subnets" {
  description = "Map of subnet key -> { id, name, address_prefixes, vnet_key, resource_group_name }."
  type = map(object({
    id                  = string
    name                = string
    address_prefixes    = list(string)
    vnet_key            = string
    resource_group_name = string
  }))
}

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}