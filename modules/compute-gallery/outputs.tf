# ============================================================
# COMPUTE GALLERY MODULE — OUTPUTS
# ============================================================

output "compute_galleries" {
  description = "Map of gallery key -> { id, name, unique_name }."
  value = {
    for key, gallery in azurerm_shared_image_gallery.this :
    key => {
      id          = gallery.id
      name        = gallery.name
      unique_name = gallery.unique_name
    }
  }
}

output "shared_images" {
  description = "Map of image key (gallery::image) -> { id, name, os_type }."
  value = {
    for key, image in azurerm_shared_image.this :
    key => {
      id      = image.id
      name    = image.name
      os_type = image.os_type
    }
  }
}

output "shared_image_versions" {
  description = "Map of version key (gallery::image::version) -> { id, name }."
  value = {
    for key, version in azurerm_shared_image_version.this :
    key => {
      id   = version.id
      name = version.name
    }
  }
}
