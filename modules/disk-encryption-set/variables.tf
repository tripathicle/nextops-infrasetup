# ============================================================
# DISK ENCRYPTION SET MODULE — INPUT VARIABLES
# ============================================================

variable "disk_encryption_sets" {
  description = "Map of DES key -> { name, resource_group_key, key_vault_key_id, key_vault_id, identity_type, identity_ids, auto_key_rotation_enabled, encryption_type }."
  type = map(object({
    name                      = string
    resource_group_key        = string
    key_vault_key_id          = string
    key_vault_id              = string
    identity_type             = optional(string, "SystemAssigned")
    identity_ids              = optional(list(string), [])
    auto_key_rotation_enabled = optional(bool, false)
    encryption_type           = optional(string, "EncryptionAtRestWithCustomerKey")
  }))
  default = {}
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
