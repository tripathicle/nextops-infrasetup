# ============================================================
# PARENT LOCALS — stage
# ============================================================

locals {
  workload_name = var.project_name

  rg_keys = {
    stage = "stage"
  }

  common_tags = merge(var.common_tags, {
    project     = var.project_name
    environment = var.environment
    managed_by  = "terraform"
  })

  stage_vnets = {
    for key, vnet in var.vnets :
    key => vnet if key == "stage"
  }

  stage_subnets = {
    for key, subnet in var.subnets :
    key => subnet if subnet.vnet_key == "stage"
  }
}