# ============================================================
# COMPUTE GALLERY MODULE — INPUT VARIABLES
# ============================================================

variable "compute_galleries" {
  description = "Map of Compute Gallery key -> gallery, images and versions configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    description        = optional(string, "")
    sharing_permission = optional(string, "Private")
    community_gallery = optional(object({
      eula            = string
      prefix          = string
      publisher_email = string
      publisher_uri   = string
    }), null)
    images = optional(map(object({
      name        = string
      os_type     = string
      description = optional(string, "")
      identifier = object({
        publisher = string
        offer     = string
        sku       = string
      })
      architecture                        = optional(string, "x64")
      hyper_v_generation                  = optional(string, "V1")
      specialized                         = optional(bool, false)
      trusted_launch_enabled              = optional(bool, false)
      accelerated_network_support_enabled = optional(bool, false)
      versions = optional(map(object({
        name                = string
        managed_image_id    = optional(string, null)
        os_disk_snapshot_id = optional(string, null)
        blob_uri            = optional(string, null)
        storage_account_id  = optional(string, null)
        exclude_from_latest = optional(bool, false)
        end_of_life_date    = optional(string, null)
        target_regions = list(object({
          name                   = string
          regional_replica_count = optional(number, 1)
          disk_encryption_set_id = optional(string, null)
          storage_account_type   = optional(string, "Standard_LRS")
        }))
      })), {})
    })), {})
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
