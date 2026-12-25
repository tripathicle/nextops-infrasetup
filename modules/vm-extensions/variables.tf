# ============================================================
# VM EXTENSIONS MODULE — INPUT VARIABLES
# ============================================================

variable "vm_extensions" {
  description = "Map of extension key -> VM extension configuration."
  type = map(object({
    name                        = string
    virtual_machine_id          = string
    publisher                   = string
    type                        = string
    type_handler_version        = string
    auto_upgrade_minor_version  = optional(bool, true)
    automatic_upgrade_enabled   = optional(bool, true)
    settings                    = optional(string, null)
    protected_settings          = optional(string, null)
    provision_after_extensions  = optional(list(string), [])
    failure_suppression_enabled = optional(bool, false)
  }))
  default = {}
}

variable "vmss_extensions" {
  description = "Map of extension key -> VMSS extension configuration."
  type = map(object({
    name                         = string
    virtual_machine_scale_set_id = string
    publisher                    = string
    type                         = string
    type_handler_version         = string
    auto_upgrade_minor_version   = optional(bool, true)
    automatic_upgrade_enabled    = optional(bool, true)
    settings                     = optional(string, null)
    protected_settings           = optional(string, null)
    provision_after_extensions   = optional(list(string), [])
    failure_suppression_enabled  = optional(bool, false)
  }))
  default = {}
}

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}
