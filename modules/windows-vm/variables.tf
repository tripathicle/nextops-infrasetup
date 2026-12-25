# ============================================================
# WINDOWS VIRTUAL MACHINE MODULE — INPUT VARIABLES
# ============================================================

variable "windows_virtual_machines" {
  description = "Map of Windows VM key -> configuration. Consumes existing NICs."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    zones              = optional(list(string), ["1"])

    size           = string
    admin_username = string
    admin_password = string

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = optional(object({
      caching                = optional(string, "ReadWrite")
      storage_account_type   = optional(string, "StandardSSD_LRS")
      disk_size_gb           = optional(number, 30)
      disk_encryption_set_id = optional(string, null)
    }), {})

    data_disks = optional(list(object({
      name                   = string
      disk_size_gb           = number
      lun                    = number
      caching                = string
      create_option          = optional(string, "Empty")
      storage_account_type   = optional(string, "StandardSSD_LRS")
      disk_encryption_set_id = optional(string, null)
    })), [])

    custom_data                = optional(string, "")
    automatic_updates_enabled  = optional(bool, true)
    patch_mode                 = optional(string, "AutomaticByOS")
    provision_vm_agent         = optional(bool, true)
    allow_extension_operations = optional(bool, true)
    secure_boot_enabled        = optional(bool, false)
    vtpm_enabled               = optional(bool, false)
    boot_diagnostics_enabled   = optional(bool, false)
    license_type               = optional(string, null)
    timezone                   = optional(string, null)
    computer_name              = optional(string, null)

    availability_set_id          = optional(string, null)
    proximity_placement_group_id = optional(string, null)
    dedicated_host_id            = optional(string, null)

    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }), null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, vm in var.windows_virtual_machines :
      vm.zones == null || alltrue([for z in vm.zones : contains(["1", "2", "3"], z)])
    ])
    error_message = "zones must contain only '1', '2' or '3'."
  }

  validation {
    condition = alltrue([
      for key, vm in var.windows_virtual_machines :
      alltrue([for disk in vm.data_disks : disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767 && disk.lun >= 0 && disk.lun <= 63])
    ])
    error_message = "Data disks must be 1-32767 GB with LUN 0-63."
  }

  validation {
    condition = alltrue([
      for key, vm in var.windows_virtual_machines :
      contains(["Manual", "AutomaticByOS", "AutomaticByPlatform"], vm.patch_mode)
    ])
    error_message = "patch_mode must be Manual, AutomaticByOS or AutomaticByPlatform."
  }
}

variable "network_interfaces" {
  description = "Map of NIC key -> { id, name, private_ip_address, subnet_key, resource_group_name }."
  type = map(object({
    id                  = string
    name                = string
    private_ip_address  = string
    subnet_key          = string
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
