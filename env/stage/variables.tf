# ============================================================
# PARENT VARIABLES — stage
# ============================================================

# ----------------------------------------------------------
# PROJECT & ENVIRONMENT
# ----------------------------------------------------------

variable "project_name" {
  description = "Project name."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name)) && length(var.project_name) <= 20
    error_message = "project_name must be lowercase alphanumeric with hyphens, max 20 chars."
  }
}

variable "environment" {
  description = "Deployment environment: stage."
  type        = string

  validation {
    condition     = contains(["dev", "stage", "prod"], var.environment)
    error_message = "environment must be one of: dev, stage, prod."
  }
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "swedencentral"

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
  sensitive   = true
}

# ----------------------------------------------------------
# GOVERNANCE TAGS
# ----------------------------------------------------------

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}

# ----------------------------------------------------------
# RESOURCE GROUPS
# ----------------------------------------------------------

variable "resource_groups" {
  description = "Map of RG key -> { name, location }."
  type = map(object({
    name     = string
    location = string
  }))

  validation {
    condition     = length(var.resource_groups) > 0
    error_message = "At least one Resource Group must be defined."
  }

  validation {
    condition     = contains(keys(var.resource_groups), "stage")
    error_message = "resource_groups must include 'stage' key."
  }
}

variable "prevent_destroy" {
  description = "Prevent RG destroy."
  type        = bool
  default     = true
}

# ----------------------------------------------------------
# VNET & SUBNET
# ----------------------------------------------------------

variable "vnets" {
  description = "Map of VNet key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    address_space      = list(string)
  }))

  validation {
    condition     = length(var.vnets) > 0
    error_message = "At least one VNet must be defined."
  }

  validation {
    condition     = contains(keys(var.vnets), "stage")
    error_message = "vnets must include 'stage' key."
  }
}

variable "subnets" {
  description = "Map of subnet key -> configuration."
  type = map(object({
    name                                          = string
    vnet_key                                      = string
    resource_group_key                            = string
    address_prefixes                              = list(string)
    private_endpoint_network_policies             = optional(string, "Disabled")
    private_link_service_network_policies_enabled = optional(bool, true)
    default_outbound_access_enabled               = optional(bool, true)
    service_endpoints                             = optional(list(string), [])
  }))

  validation {
    condition     = length(var.subnets) > 0
    error_message = "At least one subnet must be defined."
  }
}

# ----------------------------------------------------------
# NSG & ASSOCIATIONS
# ----------------------------------------------------------

variable "network_security_groups" {
  description = "Map of NSG key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    security_rules = map(object({
      name                         = string
      priority                     = number
      direction                    = string
      access                       = string
      protocol                     = string
      source_port_range            = optional(string, "*")
      destination_port_range       = optional(string, "*")
      source_address_prefix        = optional(string, null)
      destination_address_prefix   = optional(string, null)
      source_address_prefixes      = optional(list(string), null)
      destination_address_prefixes = optional(list(string), null)
      description                  = string
    }))
  }))

  validation {
    condition     = length(var.network_security_groups) > 0
    error_message = "At least one NSG must be defined."
  }
}

variable "nsg_associations" {
  description = "Map of association key -> { subnet_key, nsg_key }."
  type = map(object({
    subnet_key = string
    nsg_key    = string
  }))

  validation {
    condition     = length(var.nsg_associations) > 0
    error_message = "At least one NSG association must be defined."
  }
}

# ----------------------------------------------------------
# NETWORK INTERFACES
# ----------------------------------------------------------

variable "network_interfaces" {
  description = "Map of NIC key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    ip_configuration = object({
      name                          = string
      private_ip_address_allocation = string
      private_ip_address            = optional(string, null)
      public_ip_key                 = optional(string, "")
    })
  }))

  validation {
    condition     = length(var.network_interfaces) > 0
    error_message = "At least one NIC must be defined."
  }
}

# ----------------------------------------------------------
# LINUX VMs
# ----------------------------------------------------------

variable "virtual_machines" {
  description = "Map of Linux VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    zones              = list(string)
    os_type            = string
    size               = string
    admin_username     = string
    admin_ssh_key      = optional(string, null)
    admin_password     = optional(string, null)
    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })
    os_disk = optional(object({
      caching              = optional(string, "ReadWrite")
      storage_account_type = optional(string, "StandardSSD_LRS")
      disk_size_gb         = optional(number, 30)
    }), {})
    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))
    custom_data           = optional(string, "")
    disable_password_auth = bool
  }))
}

# ----------------------------------------------------------
# POSTGRESQL VM
# ----------------------------------------------------------

variable "postgresql_vms" {
  description = "Map of PostgreSQL VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    vm_size            = string
    admin_username     = string
    os_disk_size_gb    = number
    os_disk_type       = string
    admin_password     = optional(string, null)

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))

    custom_data           = optional(string, "")
    ssh_public_key        = optional(string, null)
    disable_password_auth = bool
  }))
  default = {}
}

# ----------------------------------------------------------
# CREDENTIALS
# ----------------------------------------------------------

variable "admin_username" {
  description = "Admin username."
  type        = string
  default     = "azureuser"

  validation {
    condition     = length(trimspace(var.admin_username)) >= 1 && length(trimspace(var.admin_username)) <= 20
    error_message = "admin_username must be 1-20 chars."
  }
}

variable "admin_ssh_public_key" {
  description = "SSH public key."
  type        = string
  sensitive   = true

  validation {
    condition = (
      length(trimspace(var.admin_ssh_public_key)) > 0 &&
      (
        startswith(trimspace(var.admin_ssh_public_key), "ssh-rsa") ||
        startswith(trimspace(var.admin_ssh_public_key), "ssh-ed25519") ||
        startswith(trimspace(var.admin_ssh_public_key), "ecdsa-sha2-")
      )
    )
    error_message = "admin_ssh_public_key must be valid."
  }
}

variable "postgresql_admin_password" {
  description = "PostgreSQL password."
  type        = string
  sensitive   = true
  default     = null

  validation {
    condition     = var.postgresql_admin_password == null || length(trimspace(var.postgresql_admin_password)) > 0
    error_message = "postgresql_admin_password must not be empty when provided."
  }
}