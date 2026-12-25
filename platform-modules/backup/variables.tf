# ============================================================
# AZURE BACKUP MODULE â€” INPUT VARIABLES
# ============================================================

variable "recovery_services_vault_name" {
  description = "Recovery Services Vault name."
  type        = string
}

variable "recovery_services_vault_resource_group_key" {
  description = "Resource group key for the vault."
  type        = string
}

variable "backup_policy_name" {
  description = "VM Backup Policy name."
  type        = string
  default     = "daily-24h-retention"
}

variable "backup_policy_type" {
  description = "Backup policy type: V1 (Standard) or V2 (Enhanced)."
  type        = string
  default     = "V1"
}

variable "backup_timezone" {
  description = "Backup timezone."
  type        = string
  default     = "Central European Standard Time"
}

variable "backup_frequency" {
  description = "Backup frequency: Daily or Weekly."
  type        = string
  default     = "Daily"
}

variable "backup_time" {
  description = "Backup time (HH:MM)."
  type        = string
  default     = "01:00"
}

variable "backup_weekdays" {
  description = "Weekdays for weekly/monthly/yearly retention."
  type        = list(string)
  default     = ["Sunday"]
}

variable "backup_week_of_month" {
  description = "Week of month for monthly/yearly retention."
  type        = string
  default     = "First"
}

variable "backup_month" {
  description = "Month for yearly retention."
  type        = string
  default     = "January"
}

variable "retention_daily_count" {
  description = "Daily retention count (days)."
  type        = number
  default     = 30
}

variable "retention_weekly_count" {
  description = "Weekly retention count (weeks). Set 0 to disable."
  type        = number
  default     = 4
}

variable "retention_monthly_count" {
  description = "Monthly retention count (months). Set 0 to disable."
  type        = number
  default     = 0
}

variable "retention_yearly_count" {
  description = "Yearly retention count (years). Set 0 to disable."
  type        = number
  default     = 0
}

variable "vm_backup_protection" {
  description = "Map of VM key -> { name, resource_group_key, vm_id }. vm_id injected in main.tf."
  type = map(object({
    name               = string
    resource_group_key = string
    vm_id              = string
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
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}
variable "data_protection_vaults" {
  description = "Optional Backup Vaults for PaaS/Microservices workloads (key -> configuration)."
  type = map(object({
    name                         = string
    resource_group_key           = string
    datastore_type               = string
    redundancy                   = string
    soft_delete                  = optional(string, "On")
    cross_region_restore_enabled = optional(bool, false)
    identity_type                = optional(string, null)
    identity_ids                 = optional(list(string), [])
  }))
  default = {}
}

variable "kubernetes_backups" {
  description = "Optional AKS backup policies and instances using a data protection vault key."
  type = map(object({
    name                              = string
    resource_group_key                = string
    vault_key                         = string
    kubernetes_cluster_id             = string
    snapshot_resource_group_name      = string
    location                          = string
    backup_repeating_time_intervals   = list(string)
    default_retention_duration        = string
    default_retention_data_store_type = optional(string, "OperationalStore")
  }))
  default = {}
}

