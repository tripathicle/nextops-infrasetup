# ============================================================
# WINDOWS VM SCALE SET MODULE — INPUT VARIABLES
# ============================================================

variable "windows_vmss_scale_sets" {
  description = "Map of Windows VMSS key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    sku       = string
    instances = number

    upgrade_mode                      = optional(string, "Automatic")
    overprovision                     = optional(bool, true)
    zone_balance                      = optional(bool, true)
    zones                             = optional(list(string), ["1", "2", "3"])
    automatic_instance_repair_enabled = optional(bool, false)
    load_balancer_backend_pool_ids    = optional(list(string), [])

    admin_username = string
    admin_password = string

    computer_name_prefix = optional(string, null)
    custom_data          = optional(string, "")

    secure_boot_enabled          = optional(bool, false)
    vtpm_enabled                 = optional(bool, false)
    boot_diagnostics_enabled     = optional(bool, false)
    license_type                 = optional(string, null)
    timezone                     = optional(string, null)
    proximity_placement_group_id = optional(string, null)

    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = object({
      storage_account_type   = optional(string, "StandardSSD_LRS")
      caching                = optional(string, "ReadWrite")
      disk_size_gb           = optional(number, 30)
      disk_encryption_set_id = optional(string, null)
    })

    data_disks = optional(list(object({
      name                   = string
      caching                = string
      create_option          = optional(string, "Empty")
      disk_size_gb           = number
      lun                    = number
      storage_account_type   = string
      disk_encryption_set_id = optional(string, null)
    })), [])
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, vmss in var.windows_vmss_scale_sets :
      alltrue([for disk in vmss.data_disks : disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767 && disk.lun >= 0 && disk.lun <= 63])
    ])
    error_message = "VMSS data disks must be 1-32767 GB with LUN 0-63."
  }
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

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}
