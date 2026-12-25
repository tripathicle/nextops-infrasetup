# ============================================================
# COMPUTE GALLERY MODULE — AzureRM 5.16.0
# ============================================================
# Azure Compute Gallery, image definitions and image versions.
# ============================================================

locals {
  images = {
    for item in flatten([
      for gallery_key, gallery in var.compute_galleries : [
        for image_key, image in gallery.images : {
          key                = "${gallery_key}::${image_key}"
          gallery_key        = gallery_key
          gallery_name       = gallery.name
          resource_group_key = gallery.resource_group_key
          config             = image
        }
      ]
    ]) : item.key => item
  }

  image_versions = {
    for item in flatten([
      for gallery_key, gallery in var.compute_galleries : [
        for image_key, image in gallery.images : [
          for version_key, version in image.versions : {
            key                = "${gallery_key}::${image_key}::${version_key}"
            gallery_key        = gallery_key
            image_name         = image.name
            resource_group_key = gallery.resource_group_key
            config             = version
          }
        ]
      ]
    ]) : item.key => item
  }
}

resource "azurerm_shared_image_gallery" "this" {
  for_each = var.compute_galleries

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  description         = length(trimspace(each.value.description)) > 0 ? each.value.description : null
  tags                = var.common_tags

  dynamic "sharing" {
    for_each = each.value.sharing_permission == "Private" ? [] : [each.value.sharing_permission]
    content {
      permission = sharing.value

      dynamic "community_gallery" {
        for_each = sharing.value == "Community" && each.value.community_gallery != null ? [each.value.community_gallery] : []
        content {
          eula            = community_gallery.value.eula
          prefix          = community_gallery.value.prefix
          publisher_email = community_gallery.value.publisher_email
          publisher_uri   = community_gallery.value.publisher_uri
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = can(regex("^[a-zA-Z0-9._-]{1,80}$", each.value.name))
      error_message = "Compute Gallery name must be 1-80 chars, alphanumeric, underscore, hyphen or period."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = contains(["Private", "Groups", "Community"], each.value.sharing_permission)
      error_message = "sharing_permission must be Private, Groups or Community."
    }

    precondition {
      condition     = each.value.sharing_permission != "Community" || each.value.community_gallery != null
      error_message = "community_gallery must be provided when sharing_permission is Community."
    }
  }
}

resource "azurerm_shared_image" "this" {
  for_each = local.images

  name                                = each.value.config.name
  gallery_name                        = each.value.gallery_name
  resource_group_name                 = var.resource_groups[each.value.resource_group_key].name
  location                            = var.resource_groups[each.value.resource_group_key].location
  os_type                             = each.value.config.os_type
  description                         = length(trimspace(each.value.config.description)) > 0 ? each.value.config.description : null
  architecture                        = each.value.config.architecture
  hyper_v_generation                  = each.value.config.hyper_v_generation
  specialized                         = each.value.config.specialized
  trusted_launch_enabled              = each.value.config.trusted_launch_enabled
  accelerated_network_support_enabled = each.value.config.accelerated_network_support_enabled
  tags                                = var.common_tags

  identifier {
    publisher = each.value.config.identifier.publisher
    offer     = each.value.config.identifier.offer
    sku       = each.value.config.identifier.sku
  }

  lifecycle {
    precondition {
      condition     = contains(["Linux", "Windows"], each.value.config.os_type)
      error_message = "Shared image os_type must be Linux or Windows."
    }

    precondition {
      condition     = contains(["x64", "Arm64"], each.value.config.architecture)
      error_message = "Shared image architecture must be x64 or Arm64."
    }

    precondition {
      condition     = contains(["V1", "V2"], each.value.config.hyper_v_generation)
      error_message = "Shared image hyper_v_generation must be V1 or V2."
    }

    precondition {
      condition = alltrue([
        for value in [
          each.value.config.identifier.publisher,
          each.value.config.identifier.offer,
          each.value.config.identifier.sku
        ] : length(trimspace(value)) > 0
      ])
      error_message = "Shared image identifier publisher, offer and sku must be non-empty."
    }
  }
}

resource "azurerm_shared_image_version" "this" {
  for_each = local.image_versions

  name                = each.value.config.name
  gallery_name        = var.compute_galleries[each.value.gallery_key].name
  image_name          = each.value.image_name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  managed_image_id    = each.value.config.managed_image_id
  os_disk_snapshot_id = each.value.config.os_disk_snapshot_id
  blob_uri            = each.value.config.blob_uri
  storage_account_id  = each.value.config.storage_account_id
  exclude_from_latest = each.value.config.exclude_from_latest
  end_of_life_date    = each.value.config.end_of_life_date
  tags                = var.common_tags

  dynamic "target_region" {
    for_each = each.value.config.target_regions
    content {
      name                   = target_region.value.name
      regional_replica_count = target_region.value.regional_replica_count
      disk_encryption_set_id = target_region.value.disk_encryption_set_id
      storage_account_type   = target_region.value.storage_account_type
    }
  }

  lifecycle {
    precondition {
      condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", each.value.config.name))
      error_message = "Shared image version must use semantic version format, e.g. 1.0.0."
    }

    precondition {
      condition = length([
        for source in [each.value.config.managed_image_id, each.value.config.os_disk_snapshot_id, each.value.config.blob_uri] :
        source if source != null
      ]) == 1
      error_message = "Exactly one of managed_image_id, os_disk_snapshot_id or blob_uri must be set."
    }

    precondition {
      condition     = each.value.config.blob_uri == null || each.value.config.storage_account_id != null
      error_message = "storage_account_id is required when blob_uri is set."
    }

    precondition {
      condition     = length(each.value.config.target_regions) > 0
      error_message = "At least one target_region must be provided for an image version."
    }

    precondition {
      condition = alltrue([
        for region in each.value.config.target_regions :
        contains(["Standard_LRS", "Premium_LRS", "Standard_ZRS"], region.storage_account_type)
      ])
      error_message = "target_region storage_account_type must be Standard_LRS, Premium_LRS or Standard_ZRS."
    }
  }
}
